codeunit 50200 "I2I E-Inv. JSON Builder"
{

    var
        Helper: Codeunit "I2I E-Inv. Data Helper";
        SourceLineNos: List of [Integer];
        JSONValidationFailedErr: Label 'The e-invoice cannot be built. Fix the following:%1', Comment = '%1 = document validation errors';
        MissingAEDRateErr: Label 'No AED exchange rate is available for document %1.', Comment = '%1 = document no.';

    procedure BuildJSON(DocumentNo: Code[20]; DocumentType: Enum "Sales Document Type"): Text
    begin
        case DocumentType of
            DocumentType::"Credit Memo":
                exit(BuildCrMemoJSON(DocumentNo));
            DocumentType::Invoice:
                exit(BuildInvoiceJSON(DocumentNo));
            else
                exit('');
        end;
    end;

    procedure BuildInvoiceJSON(DocumentNo: Code[20]): Text
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        TempSalesHeader: Record "Sales Header" temporary;
        TempSalesLine: Record "Sales Line" temporary;
        Validator: Codeunit "I2I E-Invoice Validator";
        Errors: List of [Text];
    begin
        if not Validator.ValidateInvoice(DocumentNo, Errors) then
            Error(JSONValidationFailedErr, Validator.FormatValidationErrors(Errors));
        SalesInvoiceHeader.Get(DocumentNo);
        Helper.CopyPostedInvoice(SalesInvoiceHeader, TempSalesHeader, TempSalesLine);
        exit(BuildDocument(TempSalesHeader, TempSalesLine, false, SalesInvoiceHeader.SystemId, SalesInvoiceHeader.SystemCreatedAt));
    end;

    procedure BuildUnchecked(DocumentNo: Code[20]; DocumentType: Enum "Sales Document Type"): Text
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        TempSalesHeader: Record "Sales Header" temporary;
        TempSalesLine: Record "Sales Line" temporary;
    begin
        case DocumentType of
            DocumentType::Invoice:
                begin
                    SalesInvoiceHeader.Get(DocumentNo);
                    Helper.CopyPostedInvoice(SalesInvoiceHeader, TempSalesHeader, TempSalesLine);
                    exit(BuildDocument(TempSalesHeader, TempSalesLine, false, SalesInvoiceHeader.SystemId, SalesInvoiceHeader.SystemCreatedAt));
                end;
            DocumentType::"Credit Memo":
                begin
                    SalesCrMemoHeader.Get(DocumentNo);
                    Helper.CopyPostedCreditMemo(SalesCrMemoHeader, TempSalesHeader, TempSalesLine);
                    exit(BuildDocument(TempSalesHeader, TempSalesLine, true, SalesCrMemoHeader.SystemId, SalesCrMemoHeader.SystemCreatedAt));
                end;
        end;
        exit('');
    end;

    procedure GetSourceLineNos(var LineNos: List of [Integer])
    begin
        LineNos := SourceLineNos;
    end;

    procedure BuildCrMemoJSON(DocumentNo: Code[20]): Text
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        TempSalesHeader: Record "Sales Header" temporary;
        TempSalesLine: Record "Sales Line" temporary;
        Validator: Codeunit "I2I E-Invoice Validator";
        Errors: List of [Text];
    begin
        if not Validator.ValidateCreditMemo(DocumentNo, Errors) then
            Error(JSONValidationFailedErr, Validator.FormatValidationErrors(Errors));
        SalesCrMemoHeader.Get(DocumentNo);
        Helper.CopyPostedCreditMemo(SalesCrMemoHeader, TempSalesHeader, TempSalesLine);
        exit(BuildDocument(TempSalesHeader, TempSalesLine, true, SalesCrMemoHeader.SystemId, SalesCrMemoHeader.SystemCreatedAt));
    end;

    local procedure BuildDocument(var TempSalesHeader: Record "Sales Header" temporary; var TempSalesLine: Record "Sales Line" temporary; IsCreditMemo: Boolean; DocumentSystemId: Guid; CreatedAt: DateTime): Text
    var
        Setup: Record "I2I E-Invoice Setup";
        Customer: Record Customer;
        Envelope: JsonObject;
        DocumentType: JsonObject;
        Payload: JsonObject;
        Header: JsonObject;
        Parties: JsonObject;
        Extensions: JsonObject;
        LineItems: JsonArray;
        TaxTotals: JsonArray;
        Totals: JsonObject;
        Modifiers: JsonArray;
        ModifierNames: List of [Text];
        ModifierName: Text;
        DocumentCurrencyISO: Code[10];
        TaxCurrencyISO: Code[10];
        DocumentBase: Text;
        JSONText: Text;
        AEDRate: Decimal;
        NeedsAED: Boolean;
        TotalNet: Decimal;
        TotalTax: Decimal;
        TotalGross: Decimal;
    begin
        if not Setup.Get() then
            Clear(Setup);
        Clear(SourceLineNos);
        Customer.Get(TempSalesHeader."Bill-to Customer No.");

        DocumentCurrencyISO := Helper.GetDocumentCurrencyISO(TempSalesHeader."Currency Code");
        TaxCurrencyISO := Helper.GetTaxCurrencyISO();
        NeedsAED := DocumentCurrencyISO <> TaxCurrencyISO;
        if NeedsAED then
            if not Helper.TryGetAEDRate(TempSalesHeader."Currency Code", TempSalesHeader."Currency Factor", TempSalesHeader."Posting Date", AEDRate) then
                Error(MissingAEDRateErr, TempSalesHeader."No.");

        Helper.GetTransactionTypeModifiers(TempSalesHeader."Transaction Type", ModifierNames);
        foreach ModifierName in ModifierNames do
            Modifiers.Add(ModifierName);

        if IsCreditMemo then
            DocumentBase := 'credit_note'
        else
            DocumentBase := 'tax_invoice';
        DocumentType.Add('base', DocumentBase);
        DocumentType.Add('modifiers', Modifiers);

        BuildHeader(Header, TempSalesHeader, IsCreditMemo, DocumentType, DocumentSystemId, CreatedAt, DocumentCurrencyISO, TaxCurrencyISO, NeedsAED, AEDRate);
        BuildParties(Parties, Extensions, TempSalesHeader, Customer);
        BuildLines(LineItems, TaxTotals, TempSalesLine, TempSalesHeader."Prices Including VAT", NeedsAED, AEDRate, TotalNet, TotalTax, TotalGross);

        Totals.Add('totalLineTaxableAmount', TotalNet);
        Totals.Add('totalAmountExcludingTax', TotalNet);
        Totals.Add('totalTaxAmount', TotalTax);
        Totals.Add('totalAmountIncludingTax', TotalGross);
        Totals.Add('amountDue', TotalGross);

        // Beneficiary ID goes with the Free Trade Zone modifier chosen in the Transaction Type.
        if ModifierNames.Contains('free_trade_zone') then
            Extensions.Add('ae_beneficiaryId', Helper.CleanTRN(TempSalesHeader."VAT Registration No."));
        if IsCreditMemo then begin
            Extensions.Add('ae_creditNoteReasonCode', Helper.GetCreditNoteReason(TempSalesHeader."Reason Code"));
            Extensions.Add('peppol_precedingInvoiceIssueDate', GetPrecedingInvoiceDate(TempSalesHeader."Applies-to Doc. No."));
        end;
        if NeedsAED then begin
            Extensions.Add('ae_totalAmountIncludingTaxInAED', Helper.ToAED(TotalGross, AEDRate));
            Extensions.Add('peppol_totalTaxAmountInTaxCurrency', Helper.ToAED(TotalTax, AEDRate));
        end;

        Payload.Add('header', Header);
        Payload.Add('parties', Parties);
        Payload.Add('lineItems', LineItems);
        Payload.Add('taxTotals', TaxTotals);
        Payload.Add('totals', Totals);
        if not IsCreditMemo then
            Payload.Add('payment', BuildPayment(TempSalesHeader));
        Payload.Add('extensions', Extensions);

        Envelope.Add('country', 'AE');
        Envelope.Add('environment', Helper.GetEnvironmentText(Setup));
        Envelope.Add('purpose', Helper.GetPurposeText(Setup));
        Envelope.Add('source', Helper.GetSourceText(Setup));
        Envelope.Add('documentType', DocumentType.Clone());
        Envelope.Add('payload', Payload);
        Envelope.WriteTo(JSONText);
        exit(JSONText);
    end;

    local procedure BuildHeader(var Header: JsonObject; var TempSalesHeader: Record "Sales Header" temporary; IsCreditMemo: Boolean; DocumentType: JsonObject; DocumentSystemId: Guid; CreatedAt: DateTime; DocumentCurrencyISO: Code[10]; TaxCurrencyISO: Code[10]; NeedsAED: Boolean; AEDRate: Decimal)
    var
        ExchangeRate: JsonObject;
        InvoicePeriod: JsonObject;
        BillingFrequency: Text;
    begin
        Header.Add('documentType', DocumentType.Clone());
        Header.Add('documentNumber', TempSalesHeader."No.");
        Header.Add('uuid', Helper.GuidText(DocumentSystemId));
        Header.Add('issueDate', Helper.DateText(TempSalesHeader."Posting Date"));
        Header.Add('currency', DocumentCurrencyISO);
        if NeedsAED then begin
            Header.Add('taxCurrency', TaxCurrencyISO);
            ExchangeRate.Add('rate', AEDRate);
            Header.Add('exchangeRate', ExchangeRate);
        end;
        if (not IsCreditMemo) and (TempSalesHeader."Due Date" <> 0D) then
            Header.Add('dueDate', Helper.DateText(TempSalesHeader."Due Date"));
        // Preceding invoice reference (IBG-03): mandatory for credit notes. Left out when empty, so Complyance
        // reports it as missing instead of receiving "".
        if IsCreditMemo then
            AddText(Header, 'referenceId', TempSalesHeader."Applies-to Doc. No.");

        if TempSalesHeader."I2I Invoice Period Start Date" <> 0D then begin
            InvoicePeriod.Add('startDate', Helper.DateText(TempSalesHeader."I2I Invoice Period Start Date"));
            InvoicePeriod.Add('endDate', Helper.DateText(TempSalesHeader."I2I Invoice Period End Date"));
        end;
        BillingFrequency := Helper.GetBillingFrequency(TempSalesHeader."I2I Billing Frequency");
        if BillingFrequency <> '' then
            InvoicePeriod.Add('frequency', BillingFrequency);
        if InvoicePeriod.Keys().Count() > 0 then
            Header.Add('invoicePeriod', InvoicePeriod);
        // Invoice note (IBT-022): required when Billing Frequency (BTAE-06) is Others. Sent whenever it is filled.
        AddText(Header, 'additionalNotes', TempSalesHeader."I2I Billing Frequency Note");
    end;

    local procedure BuildParties(var Parties: JsonObject; var Extensions: JsonObject; var TempSalesHeader: Record "Sales Header" temporary; Customer: Record Customer)
    var
        CompanyInformation: Record "Company Information";
        Validator: Codeunit "I2I E-Invoice Validator";
        Seller: JsonObject;
        Buyer: JsonObject;
        Delivery: JsonObject;
        Scheme: Text;
        ParticipantID: Text;
        BuyerCountryISO: Code[10];
        BuyerTRN: Text;
        BuyerState: Text;
    begin
        CompanyInformation.Get();

        Seller.Add('name', CompanyInformation.Name);
        AddText(Seller, 'tradeName', CompanyInformation."Name 2");
        Helper.GetPeppolID(Helper.GetSellerPeppolIDValue(), CompanyInformation."VAT Registration No.", Scheme, ParticipantID);
        Seller.Add('peppolId', ParticipantID);
        Extensions.Add('peppol_seller_peppolIdScheme', Scheme);
        Seller.Add('taxIds', TaxIdArray(Helper.CleanTRN(CompanyInformation."VAT Registration No.")));
        Seller.Add('registrationNumbers', RegistrationArray(Helper.GetSellerRegistrationType(), CompanyInformation."Registration No."));
        Seller.Add('address', AddressObject(
            CompanyInformation.Address, CompanyInformation."Address 2", CompanyInformation.City, CompanyInformation."Post Code",
            Helper.GetSellerEmirate(),
            Helper.GetCountryISO(CompanyInformation."Country/Region Code")));
        Seller.Add('contact', ContactObject('', CompanyInformation."Phone No.", CompanyInformation."E-Mail"));
        if Helper.GetSellerRegistrationType() = 'TL' then
            AddText(Extensions, 'ae_seller_authorityName', Helper.GetSellerAuthorityName());

        BuyerCountryISO := Helper.GetCountryISO(TempSalesHeader."Bill-to Country/Region Code");
        BuyerTRN := Validator.GetBuyerTRN(TempSalesHeader, BuyerCountryISO);
        Buyer.Add('name', TempSalesHeader."Bill-to Name");
        AddText(Buyer, 'partyId', GetBuyerPartyID(TempSalesHeader."Bill-to Customer No.")); // IBT-046 Buyer identifier (Buyer Party ID)
        AddText(Buyer, 'tradeName', TempSalesHeader."Bill-to Name 2");
        Helper.GetBuyerPeppolID(Customer, Helper.HasTransactionFlag(TempSalesHeader."Transaction Type", 8), Scheme, ParticipantID);
        Buyer.Add('peppolId', ParticipantID);
        Extensions.Add('peppol_buyer_peppolIdScheme', Scheme);
        if BuyerTRN <> '' then
            Buyer.Add('taxIds', TaxIdArray(BuyerTRN));
        Buyer.Add('registrationNumbers', RegistrationArray(Customer."I2I Registration Type", TempSalesHeader."Registration Number"));
        BuyerState := Helper.GetBuyerSubdivision(TempSalesHeader);
        Buyer.Add('address', AddressObject(
            TempSalesHeader."Bill-to Address", TempSalesHeader."Bill-to Address 2", TempSalesHeader."Bill-to City",
            TempSalesHeader."Bill-to Post Code", BuyerState, BuyerCountryISO));
        Buyer.Add('contact', ContactObject(TempSalesHeader."Bill-to Contact", TempSalesHeader."Sell-to Phone No.", TempSalesHeader."Sell-to E-Mail"));
        if Customer."I2I Registration Type" = 'TL' then
            AddText(Extensions, 'ae_buyer_authorityName', Customer."I2I Trade Lic. Iss. Authority");

        BuildDelivery(Delivery, TempSalesHeader);

        Parties.Add('seller', Seller);
        Parties.Add('buyer', Buyer);
        Parties.Add('delivery', Delivery);
    end;

    // Buyer Party ID (IBT-046): the customer's GLN when the customer is set to use it in electronic documents,
    // otherwise the customer no. (the buyer's internal party ID).
    local procedure GetBuyerPartyID(CustomerNo: Code[20]): Text
    var
        Customer: Record Customer;
    begin
        if Customer.Get(CustomerNo) then
            if Customer."Use GLN in Electronic Document" and (Customer.GLN <> '') then
                exit(Customer.GLN);
        exit(CustomerNo);
    end;

    local procedure BuildDelivery(var Delivery: JsonObject; var TempSalesHeader: Record "Sales Header" temporary)
    var
        CountryISO: Code[10];
        State: Text;
    begin
        if Helper.TrimText(TempSalesHeader."Ship-to Address" + TempSalesHeader."Ship-to Address 2" + TempSalesHeader."Ship-to City") <> '' then begin
            CountryISO := Helper.GetCountryISO(TempSalesHeader."Ship-to Country/Region Code");
            State := Helper.GetShipToSubdivision(TempSalesHeader);
            Delivery.Add('address', AddressObject(
                TempSalesHeader."Ship-to Address", TempSalesHeader."Ship-to Address 2", TempSalesHeader."Ship-to City",
                TempSalesHeader."Ship-to Post Code", State, CountryISO));
            exit;
        end;

        CountryISO := Helper.GetCountryISO(TempSalesHeader."Bill-to Country/Region Code");
        State := Helper.GetBuyerSubdivision(TempSalesHeader);
        Delivery.Add('address', AddressObject(
            TempSalesHeader."Bill-to Address", TempSalesHeader."Bill-to Address 2", TempSalesHeader."Bill-to City",
            TempSalesHeader."Bill-to Post Code", State, CountryISO));
    end;

    local procedure BuildLines(var LineItems: JsonArray; var TaxTotals: JsonArray; var TempSalesLine: Record "Sales Line" temporary; PricesIncludingVAT: Boolean; NeedsAED: Boolean; AEDRate: Decimal; var TotalNet: Decimal; var TotalTax: Decimal; var TotalGross: Decimal)
    var
        Setup: Record "I2I E-Invoice Setup";
        LineItem: JsonObject;
        Price: JsonObject;
        LineExtensions: JsonObject;
        Classification: JsonObject;
        SubtotalKeys: List of [Text];
        SubtotalBase: Dictionary of [Text, Decimal];
        SubtotalTax: Dictionary of [Text, Decimal];
        SubtotalCategory: Dictionary of [Text, Text];
        SubtotalRate: Dictionary of [Text, Decimal];
        SubtotalReason: Dictionary of [Text, Text];
        SubtotalReasonCode: Dictionary of [Text, Text];
        TaxCategory: Code[10];
        ClauseCode: Text;
        ClauseText: Text;
        SACCode: Code[20];
        SubtotalKey: Text;
        Description: Text;
        LineNo: Integer;
        LineTax: Decimal;
        GrossPrice: Decimal;
        DiscountPerUnit: Decimal;
        VATDivisor: Decimal;
        Value: Decimal;
        SendItemType: Boolean;
    begin
        if Setup.Get() then
            SendItemType := Setup."I2I Send Item Type";
        TempSalesLine.Reset();
        if TempSalesLine.FindSet() then
            repeat
                if Helper.IsReportableLine(TempSalesLine) then begin
                    Clear(LineItem);
                    Clear(Price);
                    Clear(LineExtensions);
                    Clear(Classification);
                    LineNo += 1;
                    SourceLineNos.Add(TempSalesLine."Line No.");
                    TaxCategory := Helper.GetTaxCategory(TempSalesLine);
                    LineTax := TempSalesLine."Amount Including VAT" - TempSalesLine.Amount;

                    LineItem.Add('id', Format(LineNo));
                    LineItem.Add('name', TempSalesLine.Description);
                    Description := Helper.TrimText(TempSalesLine.Description + ' ' + TempSalesLine."Description 2");
                    LineItem.Add('description', Description);
                    LineItem.Add('quantity', TempSalesLine.Quantity);
                    LineItem.Add('unitCode', Helper.GetLineUnitCode(TempSalesLine));

                    VATDivisor := 1;
                    if PricesIncludingVAT then
                        VATDivisor := 1 + TempSalesLine."VAT %" / 100;
                    GrossPrice := Round(TempSalesLine."Unit Price" / VATDivisor, 0.00001);
                    DiscountPerUnit := 0;
                    if TempSalesLine.Quantity <> 0 then
                        DiscountPerUnit := Round(TempSalesLine."Line Discount Amount" / VATDivisor / TempSalesLine.Quantity, 0.00001);
                    Price.Add('amount', GrossPrice - DiscountPerUnit);
                    Price.Add('grossPrice', GrossPrice);
                    Price.Add('baseQuantity', 1);
                    LineItem.Add('price', Price);

                    LineItem.Add('lineTaxableValue', TempSalesLine.Amount);
                    LineItem.Add('taxAmount', LineTax);
                    LineItem.Add('lineTotal', TempSalesLine."Amount Including VAT");
                    LineItem.Add('taxCategory', TaxCategory);
                    // No rate for exempt (E) or not-subject (O) lines (ALIGNED-IBRP-E-05 / -O-05). The key is still
                    // sent, as null, on every line: the Complyance mapping reads lineItems[].x as one list, so a key
                    // missing on one line moves the next line's value onto it (an E line got the 5% of the S line).
                    if TaxCategory in ['E', 'O'] then
                        AddNull(LineItem, 'taxRate')
                    else
                        LineItem.Add('taxRate', TempSalesLine."VAT %");

                    ClauseCode := '';
                    ClauseText := '';
                    if TaxCategory in ['E', 'O'] then
                        Helper.GetVATClause(TempSalesLine, ClauseCode, ClauseText);
                    AddTextOrNull(LineItem, 'taxExemptionReason', ClauseText);
                    AddTextOrNull(LineItem, 'taxExemptionReasonCode', ClauseCode);

                    if Helper.IsGoodsLine(TempSalesLine) then begin
                        Classification.Add('code', Helper.GetHSCode(TempSalesLine));
                        Classification.Add('scheme', 'HS');
                        LineItem.Add('commodityClassification', Classification);
                    end;

                    // Item type only when Setup > Send Item Type is on; otherwise it is sent empty.
                    if SendItemType then
                        LineExtensions.Add('ae_itemType', Helper.GetItemTypeText(TempSalesLine))
                    else
                        LineExtensions.Add('ae_itemType', '');
                    SACCode := Helper.GetSACCode(TempSalesLine);
                    if SACCode <> '' then begin
                        LineExtensions.Add('ae_serviceAccountingCode', SACCode);
                        LineExtensions.Add('ae_sacScheme', Helper.GetSACScheme());
                    end;
                    if NeedsAED then begin
                        LineExtensions.Add('ae_lineAmountInAED', Helper.ToAED(TempSalesLine.Amount, AEDRate));
                        LineExtensions.Add('ae_vatLineAmountInAED', Helper.ToAED(LineTax, AEDRate));
                    end;
                    LineItem.Add('extensions', LineExtensions);
                    LineItems.Add(LineItem);

                    TotalNet += TempSalesLine.Amount;
                    TotalTax += LineTax;
                    TotalGross += TempSalesLine."Amount Including VAT";

                    SubtotalKey := TaxCategory + '|' + Format(TempSalesLine."VAT %", 0, 9);
                    if not SubtotalKeys.Contains(SubtotalKey) then begin
                        SubtotalKeys.Add(SubtotalKey);
                        SubtotalBase.Add(SubtotalKey, 0);
                        SubtotalTax.Add(SubtotalKey, 0);
                        SubtotalCategory.Add(SubtotalKey, TaxCategory);
                        SubtotalRate.Add(SubtotalKey, TempSalesLine."VAT %");
                        SubtotalReason.Add(SubtotalKey, ClauseText);
                        SubtotalReasonCode.Add(SubtotalKey, ClauseCode);
                    end;
                    SubtotalBase.Get(SubtotalKey, Value);
                    SubtotalBase.Set(SubtotalKey, Value + TempSalesLine.Amount);
                    SubtotalTax.Get(SubtotalKey, Value);
                    SubtotalTax.Set(SubtotalKey, Value + LineTax);
                end;
            until TempSalesLine.Next() = 0;

        TaxTotals.Add(BuildTaxTotal(TotalTax, SubtotalKeys, SubtotalBase, SubtotalTax, SubtotalCategory, SubtotalRate, SubtotalReason, SubtotalReasonCode));
    end;

    local procedure BuildTaxTotal(TotalTax: Decimal; SubtotalKeys: List of [Text]; SubtotalBase: Dictionary of [Text, Decimal]; SubtotalTax: Dictionary of [Text, Decimal]; SubtotalCategory: Dictionary of [Text, Text]; SubtotalRate: Dictionary of [Text, Decimal]; SubtotalReason: Dictionary of [Text, Text]; SubtotalReasonCode: Dictionary of [Text, Text]): JsonObject
    var
        TaxTotal: JsonObject;
        Subtotal: JsonObject;
        Subtotals: JsonArray;
        SubtotalKey: Text;
        Category: Text;
        TextValue: Text;
        Value: Decimal;
    begin
        foreach SubtotalKey in SubtotalKeys do begin
            Clear(Subtotal);
            SubtotalBase.Get(SubtotalKey, Value);
            Subtotal.Add('taxableAmount', Value);
            SubtotalTax.Get(SubtotalKey, Value);
            Subtotal.Add('taxAmount', Value);
            SubtotalCategory.Get(SubtotalKey, Category);
            Subtotal.Add('taxCategory', Category);
            // No rate in the E / O breakdown (IBR-119, IBR-121). Sent as null so every breakdown keeps its own
            // values in the Complyance mapping (see the line items).
            if Category in ['E', 'O'] then
                AddNull(Subtotal, 'percent')
            else begin
                SubtotalRate.Get(SubtotalKey, Value);
                Subtotal.Add('percent', Value);
            end;
            SubtotalReason.Get(SubtotalKey, TextValue);
            AddTextOrNull(Subtotal, 'taxExemptionReason', TextValue);
            SubtotalReasonCode.Get(SubtotalKey, TextValue);
            AddTextOrNull(Subtotal, 'taxExemptionReasonCode', TextValue);
            Subtotals.Add(Subtotal);
        end;
        TaxTotal.Add('taxAmount', TotalTax);
        TaxTotal.Add('taxSubtotals', Subtotals);
        exit(TaxTotal);
    end;

    local procedure BuildPayment(var TempSalesHeader: Record "Sales Header" temporary): JsonObject
    var
        BankAccount: Record "Bank Account";
        CompanyInformation: Record "Company Information";
        PaymentTerms: Record "Payment Terms";
        Payment: JsonObject;
        PaymentMeans: JsonObject;
        PaymentMeansArray: JsonArray;
        CreditTransfer: JsonObject;
        Terms: JsonObject;
        TermsArray: JsonArray;
        PaymentMeansCode: Text;
        IBAN: Text;
        SWIFTCode: Text;
        PayeeName: Text;
        RemittanceInfo: Text;
    begin
        PaymentMeansCode := Helper.GetPaymentMeansCode(TempSalesHeader."Payment Method Code");
        PaymentMeans.Add('paymentMeansCode', PaymentMeansCode);

        RemittanceInfo := Helper.TrimText(TempSalesHeader."I2I Remittance Reference");
        if RemittanceInfo = '' then
            RemittanceInfo := TempSalesHeader."No.";
        PaymentMeans.Add('remittanceInfo', RemittanceInfo);

        CompanyInformation.Get();
        if TempSalesHeader."Company Bank Account Code" <> '' then begin
            BankAccount.Get(TempSalesHeader."Company Bank Account Code");
            IBAN := BankAccount.IBAN;
            SWIFTCode := BankAccount."SWIFT Code";
        end else begin
            IBAN := CompanyInformation.IBAN;
            SWIFTCode := CompanyInformation."SWIFT Code";
        end;
        PayeeName := CompanyInformation.Name;
        if PaymentMeansCode = 'CREDIT_TRANSFER' then begin
            AddText(CreditTransfer, 'payeeFinancialAccountId', DelChr(IBAN, '=', ' '));
            AddText(CreditTransfer, 'payeeFinancialAccountName', PayeeName);
            AddText(CreditTransfer, 'payeeServiceProviderId', SWIFTCode);
            if CreditTransfer.Keys().Count() > 0 then
                PaymentMeans.Add('creditTransferInfo', CreditTransfer);
        end;
        PaymentMeansArray.Add(PaymentMeans);
        Payment.Add('paymentMeans', PaymentMeansArray);

        if TempSalesHeader."Payment Terms Code" <> '' then
            if PaymentTerms.Get(TempSalesHeader."Payment Terms Code") then
                if Helper.TrimText(PaymentTerms.Description) <> '' then begin
                    Terms.Add('note', PaymentTerms.Description);
                    TermsArray.Add(Terms);
                    Payment.Add('paymentTerms', TermsArray);
                end;
        exit(Payment);
    end;

    local procedure GetPrecedingInvoiceDate(InvoiceNo: Code[20]): Text
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
    begin
        if SalesInvoiceHeader.Get(InvoiceNo) then
            exit(Helper.DateText(SalesInvoiceHeader."Posting Date"));
        exit('');
    end;

    local procedure TaxIdArray(TRN: Text): JsonArray
    var
        TaxIds: JsonArray;
        TaxId: JsonObject;
    begin
        TaxId.Add('type', Helper.GetTaxScheme());
        TaxId.Add('value', TRN);
        TaxIds.Add(TaxId);
        exit(TaxIds);
    end;

    local procedure RegistrationArray(RegistrationType: Code[20]; RegistrationValue: Text): JsonArray
    var
        Registrations: JsonArray;
        Registration: JsonObject;
    begin
        if Helper.TrimText(RegistrationValue) = '' then
            exit(Registrations);
        Registration.Add('type', RegistrationType);
        Registration.Add('value', Helper.TrimText(RegistrationValue));
        Registrations.Add(Registration);
        exit(Registrations);
    end;

    local procedure AddressObject(Line1: Text; Line2: Text; City: Text; PostalCode: Text; StateOrProvince: Text; CountryISO: Code[10]): JsonObject
    var
        Address: JsonObject;
    begin
        if Helper.TrimText(Line1) = '' then begin
            Line1 := Line2;
            Line2 := '';
        end;
        AddText(Address, 'addressLine1', Line1);
        AddText(Address, 'addressLine2', Line2);
        AddText(Address, 'city', City);
        AddText(Address, 'postalCode', PostalCode);
        AddText(Address, 'stateOrProvince', StateOrProvince);
        AddText(Address, 'country', CountryISO);
        exit(Address);
    end;

    local procedure ContactObject(Name: Text; Phone: Text; Email: Text): JsonObject
    var
        Contact: JsonObject;
    begin
        AddText(Contact, 'name', Name);
        AddText(Contact, 'phone', Phone);
        AddText(Contact, 'email', Email);
        exit(Contact);
    end;

    local procedure AddText(var Target: JsonObject; PropertyName: Text; Value: Text)
    begin
        Value := Helper.TrimText(Value);
        if Value <> '' then
            Target.Add(PropertyName, Value);
    end;

    // For keys inside arrays (line items, tax breakdowns): always present, null when there is no value.
    local procedure AddTextOrNull(var Target: JsonObject; PropertyName: Text; Value: Text)
    begin
        Value := Helper.TrimText(Value);
        if Value <> '' then
            Target.Add(PropertyName, Value)
        else
            AddNull(Target, PropertyName);
    end;

    local procedure AddNull(var Target: JsonObject; PropertyName: Text)
    var
        NullValue: JsonValue;
    begin
        NullValue.SetValueToNull();
        Target.Add(PropertyName, NullValue);
    end;
}
