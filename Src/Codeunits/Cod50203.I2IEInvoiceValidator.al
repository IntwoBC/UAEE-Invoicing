codeunit 50203 "I2I E-Invoice Validator"
{

    var
        Helper: Codeunit "I2I E-Inv. Data Helper";
        ErrorLineNos: List of [Integer];
        ErrorTableNos: List of [Integer];
        ErrorSystemIds: List of [Guid];
        ReportedKeys: List of [Text];
        CurrentLineNo: Integer;
        ContextTableNo: Integer;
        ContextSystemId: Guid;
        DocumentTableNo: Integer;
        DocumentSystemId: Guid;
        IsCreditMemoDoc: Boolean;
        IsExportDoc: Boolean;
        IsOutOfScopeDoc: Boolean;
        IsContinuousSupplyDoc: Boolean;
        IsVolumeDiscount: Boolean;
        UsesGenericBuyerID: Boolean;
        BuyerCountryISO: Code[10];
        AmountDue: Decimal;
        ReportableLineCount: Integer;
        // Transaction Type rules (Modifier based validations)
        BuyerIsForeign: Boolean;
        IsExportTypeDoc: Boolean;
        ShipToCountryBlank: Boolean;
        ShipToIsForeign: Boolean;
        HasBeneficiaryID: Boolean;
        NotZeroRatedLineCount: Integer;
        FirstNotZeroRatedLineNo: Integer;
        ServiceLineCount: Integer;
        FirstServiceLineNo: Integer;
        VATLineCount: Integer;
        FirstVATLineNo: Integer;
        PeriodStartDate: Date;
        PeriodEndDate: Date;
        BillingFrequencyValue: Text;
        BillingFrequencyNote: Text;
        MandatoryErr: Label '%1: %2 (%3) is mandatory. %4', Comment = '%1 = subject, %2 = field, %3 = PINT ID, %4 = how to fix';
        ConditionalErr: Label '%1: %2 (%3) is required because %4. %5', Comment = '%1 = subject, %2 = field, %3 = PINT ID, %4 = condition, %5 = how to fix';
        MissingDocumentErr: Label 'Posted %1 %2 could not be found.', Comment = '%1 = document type, %2 = document no.';
        WrongDocumentTypeErr: Label 'The current document is not a %1.', Comment = '%1 = document type';
        SellerLbl: Label 'Seller';
        DocumentLbl: Label 'Document';
        CompanyInformationLbl: Label 'Company Information';
        EInvoiceSetupLbl: Label 'E-Invoice Setup';
        BuyerLbl: Label 'Buyer %1', Comment = '%1 = customer no.';
        LineLbl: Label 'Line %1', Comment = '%1 = line no.';
        FirstLineLbl: Label ' (first found on line %1)', Comment = '%1 = line no.';
        PaymentMethodLbl: Label 'Payment Method %1', Comment = '%1 = payment method code';
        ReasonCodeLbl: Label 'Reason Code %1', Comment = '%1 = reason code';
        UnitOfMeasureLbl: Label 'Unit of Measure %1', Comment = '%1 = unit of measure code';
        ItemLbl: Label 'Item %1', Comment = '%1 = item no.';
        VATPostingSetupLbl: Label 'VAT Posting Setup %1 / %2', Comment = '%1 = VAT bus. posting group, %2 = VAT prod. posting group';
        CurrencyISOCodeLbl: Label 'ISO Code of currency %1', Comment = '%1 = currency code';
        ExchangeRateLbl: Label '%1 exchange rate on %2', Comment = '%1 = tax currency code, %2 = posting date';
        DomesticPeppolConditionLbl: Label 'customer %1 has no Peppol ID of its own and the document is not an export', Comment = '%1 = customer no.';
        ExportPeppolConditionLbl: Label 'customer %1 has no Peppol ID of its own and the document is an export', Comment = '%1 = customer no.';
        ChooseTransactionTypeLbl: Label 'Select %1 for this document.', Comment = '%1 = the transaction type to use';
        NoMatchingTypeLbl: Label 'a Transaction Type with E-Invoicing Code %1', Comment = '%1 = 8-digit flag string';
        TransactionTypeMismatchErr: Label 'Transaction Type %1 does not match this document: %2. Select %3 instead.', Comment = '%1 = selected transaction type, %2 = reason, %3 = the transaction type to use';
        TransactionTypeIncompleteErr: Label 'Transaction Type %1 is right for this document, but: %2. Fill these fields and validate again.', Comment = '%1 = selected transaction type, %2 = what is missing';
        TransactionTypeClearedLbl: Label 'The Transaction Type has been cleared.';
        ExportNoShipToLbl: Label 'Export needs a Ship-to Country/Region Code';
        ExportShipToUAELbl: Label 'the Ship-to Country is the UAE, so it cannot be an Export (select Standard)';
        ExportCustomerUAELbl: Label 'the customer''s country is the UAE, so it cannot be an Export (select Standard)';
        ExportNotZeroRatedLbl: Label 'all export lines must be Zero Rated (Z), but line %1 is not', Comment = '%1 = line no.';
        ExportOutOfScopeLbl: Label 'an export must be a Tax Invoice (380), so it cannot also be Out of Scope';
        FreeZoneServiceLbl: Label 'Free Trade Zone gives no VAT benefit on services, but line %1 is a service', Comment = '%1 = line no.';
        FreeZoneBeneficiaryLbl: Label 'Free Trade Zone needs the Beneficiary ID (the customer''s 15-digit TRN in VAT Registration No.)';
        ContinuousStartDateLbl: Label 'Continuous Supply needs the Invoicing Period Start Date';
        ContinuousEndDateLbl: Label 'Continuous Supply needs the Invoicing Period End Date';
        ContinuousDatesLbl: Label 'the Invoicing Period End Date is before the Start Date';
        ContinuousOthersNoteLbl: Label 'Billing Frequency is Others, so the Billing Frequency Note must explain it';
        OutOfScopeVATLbl: Label 'an Out of Scope invoice cannot carry VAT, but line %1 has a VAT amount', Comment = '%1 = line no.';
        ContinuousNeededLbl: Label 'a Billing Frequency is filled, so it must include Continuous Supply';
        ContinuousNotNeededLbl: Label 'no Billing Frequency is filled, so it must not include Continuous Supply (fill Billing Frequency for a continuous supply)';
        OutOfScopeNeededLbl: Label 'every line is Exempt (E) or Out of Scope (O), so it must be an Out of Scope type (480)';
        OutOfScopeNotNeededLbl: Label 'a line is Standard Rated (S) or Zero Rated (Z), so it must be a Standard type (380), not Out of Scope';
        NoMatchingOutOfScopeTypeLbl: Label 'a Transaction Type with E-Invoicing Code %1 and Out of Scope ticked', Comment = '%1 = 8-digit flag string';

    procedure ValidateInvoice(DocumentNo: Code[20]; var Errors: List of [Text]): Boolean
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        TempSalesHeader: Record "Sales Header" temporary;
        TempSalesLine: Record "Sales Line" temporary;
    begin
        ResetTracking();
        if not SalesInvoiceHeader.Get(DocumentNo) then begin
            AddError(Errors, StrSubstNo(MissingDocumentErr, 'sales invoice', DocumentNo));
            exit(false);
        end;
        SetDocumentContext(Database::"Sales Invoice Header", SalesInvoiceHeader.SystemId);
        Helper.CopyPostedInvoice(SalesInvoiceHeader, TempSalesHeader, TempSalesLine);
        ValidateDocument(TempSalesHeader, TempSalesLine, false, Errors);
        exit(Errors.Count() = 0);
    end;

    procedure ValidateCreditMemo(DocumentNo: Code[20]; var Errors: List of [Text]): Boolean
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        TempSalesHeader: Record "Sales Header" temporary;
        TempSalesLine: Record "Sales Line" temporary;
    begin
        ResetTracking();
        if not SalesCrMemoHeader.Get(DocumentNo) then begin
            AddError(Errors, StrSubstNo(MissingDocumentErr, 'sales credit memo', DocumentNo));
            exit(false);
        end;
        SetDocumentContext(Database::"Sales Cr.Memo Header", SalesCrMemoHeader.SystemId);
        Helper.CopyPostedCreditMemo(SalesCrMemoHeader, TempSalesHeader, TempSalesLine);
        ValidateDocument(TempSalesHeader, TempSalesLine, true, Errors);
        exit(Errors.Count() = 0);
    end;

    procedure ValidateSalesOrder(SalesHeader: Record "Sales Header"; var Errors: List of [Text]): Boolean
    begin
        ResetTracking();
        if SalesHeader."Document Type" <> SalesHeader."Document Type"::Order then begin
            AddError(Errors, StrSubstNo(WrongDocumentTypeErr, 'sales order'));
            exit(false);
        end;
        ValidateUnpostedDocument(SalesHeader, false, Errors);
        exit(Errors.Count() = 0);
    end;

    procedure ValidateSalesInvoice(SalesHeader: Record "Sales Header"; var Errors: List of [Text]): Boolean
    begin
        ResetTracking();
        if SalesHeader."Document Type" <> SalesHeader."Document Type"::Invoice then begin
            AddError(Errors, StrSubstNo(WrongDocumentTypeErr, 'sales invoice'));
            exit(false);
        end;
        ValidateUnpostedDocument(SalesHeader, false, Errors);
        exit(Errors.Count() = 0);
    end;

    procedure ValidateSalesCreditMemo(SalesHeader: Record "Sales Header"; var Errors: List of [Text]): Boolean
    begin
        ResetTracking();
        if not (SalesHeader."Document Type" in [SalesHeader."Document Type"::"Credit Memo", SalesHeader."Document Type"::"Return Order"]) then begin
            AddError(Errors, StrSubstNo(WrongDocumentTypeErr, 'sales credit memo'));
            exit(false);
        end;
        ValidateUnpostedDocument(SalesHeader, true, Errors);
        exit(Errors.Count() = 0);
    end;

    procedure CheckBeforePosting(SalesHeader: Record "Sales Header"; var Errors: List of [Text]): Boolean
    begin
        ResetTracking();
        ValidateUnpostedDocument(SalesHeader, SalesHeader."Document Type" in [SalesHeader."Document Type"::"Credit Memo", SalesHeader."Document Type"::"Return Order"],
            Errors);
        exit(Errors.Count() = 0);
    end;

    procedure GetErrorLineNos(var LineNos: List of [Integer])
    begin
        LineNos := ErrorLineNos;
    end;

    procedure GetErrorContexts(var TableNos: List of [Integer]; var SystemIds: List of [Guid])
    begin
        TableNos := ErrorTableNos;
        SystemIds := ErrorSystemIds;
    end;

    procedure FormatValidationErrors(Errors: List of [Text]): Text
    var
        LineBreak: Text[2];
        ErrorMessage: Text;
        ErrorText: Text;
        Counter: Integer;
    begin
        LineBreak[1] := 13;
        LineBreak[2] := 10;
        foreach ErrorMessage in Errors do begin
            Counter += 1;
            ErrorText += LineBreak + Format(Counter) + '. ' + ErrorMessage;
        end;
        exit(ErrorText);
    end;

    procedure GetBuyerTRN(var TempSalesHeader: Record "Sales Header" temporary; CountryISO: Code[10]): Text
    begin
        if (CountryISO = 'AE') and Helper.IsValidTRN(TempSalesHeader."VAT Registration No.") then
            exit(Helper.CleanTRN(TempSalesHeader."VAT Registration No."));
        exit('');
    end;

    local procedure ValidateUnpostedDocument(SalesHeader: Record "Sales Header"; IsCreditMemo: Boolean; var Errors: List of [Text])
    var
        TempSalesHeader: Record "Sales Header" temporary;
        TempSalesLine: Record "Sales Line" temporary;
    begin
        SetDocumentContext(Database::"Sales Header", SalesHeader.SystemId);
        Helper.CopySalesDocument(SalesHeader, TempSalesHeader, TempSalesLine);
        ValidateDocument(TempSalesHeader, TempSalesLine, IsCreditMemo, Errors);
    end;

    local procedure ValidateDocument(var TempSalesHeader: Record "Sales Header" temporary; var TempSalesLine: Record "Sales Line" temporary; IsCreditMemo: Boolean; var Errors: List of [Text])
    begin
        BuildProfile(TempSalesHeader, TempSalesLine, IsCreditMemo);

        SetContext(DocumentTableNo, DocumentSystemId);
        if ReportableLineCount = 0 then begin
            Mandatory(Errors, DocumentLbl, 'At least one invoice line', 'IBG-25', 'Add a line with a quantity and amount.');
            exit;
        end;

        CheckSeller(Errors);
        CheckBuyer(TempSalesHeader, Errors);
        CheckDelivery(TempSalesHeader, Errors);
        CheckCurrency(TempSalesHeader, Errors);
        CheckPeriod(TempSalesHeader, Errors);
        CheckTransactionType(TempSalesHeader, Errors);
        if IsCreditMemoDoc then
            CheckCreditMemo(TempSalesHeader, Errors)
        else
            CheckPayment(TempSalesHeader, Errors);

        TempSalesLine.Reset();
        if TempSalesLine.FindSet() then
            repeat
                if Helper.IsReportableLine(TempSalesLine) then
                    CheckLine(TempSalesLine, Errors);
            until TempSalesLine.Next() = 0;
        CurrentLineNo := 0;
        SetContext(DocumentTableNo, DocumentSystemId);
    end;

    local procedure BuildProfile(var TempSalesHeader: Record "Sales Header" temporary; var TempSalesLine: Record "Sales Line" temporary; IsCreditMemo: Boolean)
    var
        Customer: Record Customer;
        Scheme: Text;
        ParticipantID: Text;
        ShipToCountryISO: Code[10];
        TaxCategory: Code[10];
        LineAmountTotal: Decimal;
        TaxableLines: Integer;
        NonTaxableLines: Integer;
        UncategorisedLines: Integer;
    begin
        IsCreditMemoDoc := IsCreditMemo;

        BuyerCountryISO := Helper.GetCountryISO(TempSalesHeader."Bill-to Country/Region Code");
        ShipToCountryISO := Helper.GetCountryISO(TempSalesHeader."Ship-to Country/Region Code");
        IsExportDoc := ((BuyerCountryISO <> '') and (BuyerCountryISO <> 'AE')) or ((ShipToCountryISO <> '') and (ShipToCountryISO <> 'AE'));

        IsVolumeDiscount := IsCreditMemo and (TempSalesHeader."Reason Code" <> '') and (Helper.GetCreditNoteReason(TempSalesHeader."Reason Code") = 'VOLUME_DISCOUNT');

        IsExportTypeDoc := Helper.HasTransactionFlag(TempSalesHeader."Transaction Type", 8);
        UsesGenericBuyerID := false;
        if Customer.Get(TempSalesHeader."Bill-to Customer No.") then begin
            if Helper.GetBuyerPeppolID(Customer, IsExportTypeDoc, Scheme, ParticipantID) then
                UsesGenericBuyerID := ParticipantID.EndsWith('9900000098') or ParticipantID.EndsWith('9900000099');
        end;

        IsContinuousSupplyDoc := TempSalesHeader."I2I Billing Frequency" <> '';

        // Transaction Type rules: export needs a foreign customer and a foreign Ship-to country (a foreign customer
        // with a UAE Ship-to is Standard); the Free Zone flag on the customer alone does not change the VAT treatment.
        BuyerIsForeign := (BuyerCountryISO <> '') and (BuyerCountryISO <> 'AE');
        ShipToCountryBlank := TempSalesHeader."Ship-to Country/Region Code" = '';
        ShipToIsForeign := (ShipToCountryISO <> '') and (ShipToCountryISO <> 'AE');
        HasBeneficiaryID := Helper.IsValidTRN(TempSalesHeader."VAT Registration No.");
        PeriodStartDate := TempSalesHeader."I2I Invoice Period Start Date";
        PeriodEndDate := TempSalesHeader."I2I Invoice Period End Date";
        BillingFrequencyValue := Helper.GetBillingFrequency(TempSalesHeader."I2I Billing Frequency");
        BillingFrequencyNote := Helper.TrimText(TempSalesHeader."I2I Billing Frequency Note");
        NotZeroRatedLineCount := 0;
        FirstNotZeroRatedLineNo := 0;
        ServiceLineCount := 0;
        FirstServiceLineNo := 0;
        VATLineCount := 0;
        FirstVATLineNo := 0;

        ReportableLineCount := 0;
        AmountDue := 0;
        TempSalesLine.Reset();
        if TempSalesLine.FindSet() then
            repeat
                if Helper.IsReportableLine(TempSalesLine) then begin
                    ReportableLineCount += 1;
                    AmountDue += TempSalesLine."Amount Including VAT";
                    LineAmountTotal += TempSalesLine."Line Amount";
                    TaxCategory := Helper.GetTaxCategory(TempSalesLine);
                    CountLineForTransactionType(TempSalesLine, TaxCategory);
                    case TaxCategory of
                        'S', 'Z':
                            TaxableLines += 1;
                        'E', 'O':
                            NonTaxableLines += 1;
                        else
                            UncategorisedLines += 1;
                    end;
                end;
            until TempSalesLine.Next() = 0;
        if AmountDue = 0 then
            AmountDue := LineAmountTotal;

        IsOutOfScopeDoc := (NonTaxableLines > 0) and (TaxableLines = 0) and (UncategorisedLines = 0);
    end;

    local procedure CheckSeller(var Errors: List of [Text])
    var
        CompanyInformation: Record "Company Information";
        Scheme: Text;
        ParticipantID: Text;
        Emirate: Text;
        RegistrationType: Code[20];
    begin
        if not CompanyInformation.Get() then begin
            Mandatory(Errors, SellerLbl, 'Company Information', 'IBG-04', 'Set up Company Information.');
            exit;
        end;
        SetContext(Database::"Company Information", CompanyInformation.SystemId);

        if Helper.TrimText(CompanyInformation.Name) = '' then
            Mandatory(Errors, SellerLbl, 'Name', 'IBT-027', 'Fill Name on Company Information.');

        if (Helper.TrimText(CompanyInformation."VAT Registration No.") = '') and not IsOutOfScopeDoc then
            Mandatory(Errors, SellerLbl, 'VAT Registration No. (TRN)', 'IBT-031', 'Fill the 15-digit TRN on Company Information.');

        if Helper.TrimText(CompanyInformation."Registration No.") = '' then
            Mandatory(Errors, SellerLbl, 'Registration No. (trade licence number)', 'IBT-030', 'Fill Registration No. on Company Information.');

        RegistrationType := Helper.GetSellerRegistrationType();
        if RegistrationType = '' then
            Mandatory(Errors, SellerLbl, 'Registration Type', 'BTAE-15', 'Choose it on Company Information > E-Invoicing (TL for a trade licence).')
        else
            if (RegistrationType = 'TL') and (Helper.TrimText(Helper.GetSellerAuthorityName()) = '') then
                Conditional(Errors, SellerLbl, 'Trade Lic. Iss. Authority', 'BTAE-12', 'the registration type is TL (trade licence)', 'Fill it on Company Information > E-Invoicing.');

        if Helper.TrimText(Helper.GetSellerPeppolIDValue()) = '' then
            if not Helper.GetPeppolID('', CompanyInformation."VAT Registration No.", Scheme, ParticipantID) then
                Mandatory(Errors, SellerLbl, 'Peppol ID', 'IBT-034', 'Fill Peppol ID on Company Information > E-Invoicing as 0235:<10-digit TIN>.');

        if Helper.TrimText(CompanyInformation.Address + CompanyInformation."Address 2") = '' then
            Mandatory(Errors, SellerLbl, 'Address', 'IBT-035', 'Fill Address on Company Information.');
        if Helper.TrimText(CompanyInformation.City) = '' then
            Mandatory(Errors, SellerLbl, 'City', 'IBT-037', 'Fill City on Company Information.');

        if CompanyInformation."Country/Region Code" = '' then
            Mandatory(Errors, SellerLbl, 'Country/Region Code', 'IBT-040', 'Set Country/Region Code = the UAE on Company Information.');

        Emirate := Helper.GetSellerEmirate();
        if Emirate = '' then
            Mandatory(Errors, SellerLbl, 'Emirate (County)', 'IBT-039', 'Choose the emirate in County on Company Information > E-Invoicing.');

    end;

    local procedure CheckBuyer(var TempSalesHeader: Record "Sales Header" temporary; var Errors: List of [Text])
    var
        Customer: Record Customer;
        CompanyInformation: Record "Company Information";
        Scheme: Text;
        ParticipantID: Text;
        Subject: Text;
        Emirate: Text;
    begin
        SetContext(DocumentTableNo, DocumentSystemId);
        Subject := StrSubstNo(BuyerLbl, TempSalesHeader."Bill-to Customer No.");
        if not Customer.Get(TempSalesHeader."Bill-to Customer No.") then begin
            Mandatory(Errors, Subject, 'Bill-to Customer No.', 'IBG-07', 'Choose an existing customer on the document.');
            exit;
        end;

        if Helper.TrimText(TempSalesHeader."Bill-to Name") = '' then
            Mandatory(Errors, Subject, 'Bill-to Name', 'IBT-044', 'Fill Name on the customer card, or Bill-to Name on the document.');
        if Helper.TrimText(TempSalesHeader."Bill-to Address" + TempSalesHeader."Bill-to Address 2") = '' then
            Mandatory(Errors, Subject, 'Bill-to Address', 'IBT-050', 'Fill Address on the customer card, or Bill-to Address on the document.');
        if Helper.TrimText(TempSalesHeader."Bill-to City") = '' then
            Mandatory(Errors, Subject, 'Bill-to City', 'IBT-052', 'Fill City on the customer card, or Bill-to City on the document.');

        if TempSalesHeader."Bill-to Country/Region Code" = '' then
            Mandatory(Errors, Subject, 'Bill-to Country/Region Code', 'IBT-055', 'Fill Country/Region Code on the customer card.');

        if BuyerCountryISO = 'AE' then begin
            Emirate := Helper.GetBuyerSubdivision(TempSalesHeader);
            if Emirate = '' then
                Conditional(Errors, Subject, 'Bill-to Emirate (County)', 'IBT-054', 'the buyer is in the UAE', 'Choose the emirate in Bill-to County on the customer card or the document.');

        end else
            if (BuyerCountryISO <> '') and (Helper.GetBuyerSubdivision(TempSalesHeader) = '') then
                Conditional(Errors, Subject, 'Bill-to City', 'IBT-054', 'outside the UAE the City is sent as the country subdivision', 'Fill City on the customer card or Bill-to City on the document.');

        SetContext(Database::Customer, Customer.SystemId);

        if not Helper.GetBuyerPeppolID(Customer, IsExportTypeDoc, Scheme, ParticipantID) then
            if Customer."I2I Peppol ID available" then
                Conditional(Errors, Subject, 'Peppol ID', 'IBT-049', '"Peppol ID available" is ticked on the customer card', 'Fill Peppol ID on the customer card as 0235:<10-digit TIN>, or untick "Peppol ID available".')
            else begin
                if CompanyInformation.Get() then
                    SetContext(Database::"Company Information", CompanyInformation.SystemId);
                if ReportOnce('PEPPOL|' + Format(IsExportTypeDoc)) then
                    if not IsExportTypeDoc then
                        Conditional(Errors, CompanyInformationLbl, 'Domestic Peppol ID', 'IBT-049', StrSubstNo(DomesticPeppolConditionLbl, Customer."No."), 'Fill Domestic Peppol ID on Company Information > E-Invoicing.')
                    else
                        Conditional(Errors, CompanyInformationLbl, 'Exports Peppol ID', 'IBT-049', StrSubstNo(ExportPeppolConditionLbl, Customer."No."), 'Fill Exports Peppol ID on Company Information > E-Invoicing.');
                SetContext(Database::Customer, Customer.SystemId);
            end;

        if Helper.TrimText(TempSalesHeader."Registration Number") = '' then
            Mandatory(Errors, Subject, 'Registration Number', 'IBT-047',
                ExportAware('Fill Registration Number on the customer card (it is copied to new documents).',
                            'Fill Registration Number on the customer card with the buyer''s company registration number in its own country.'));

        if not UsesGenericBuyerID then
            if Customer."I2I Registration Type" = '' then
                Mandatory(Errors, Subject, 'Registration Type', 'BTAE-16', 'Choose Registration Type on the customer card (TL for a trade licence).')
            else
                if (Customer."I2I Registration Type" = 'TL') and (Helper.TrimText(Customer."I2I Trade Lic. Iss. Authority") = '') then
                    Conditional(Errors, Subject, 'Trade Licence Issuing Authority', 'BTAE-11', 'the registration type is TL (trade licence)', 'Fill it on the customer card.');

    end;

    local procedure CheckDelivery(var TempSalesHeader: Record "Sales Header" temporary; var Errors: List of [Text])
    var
        ShipToCountryISO: Code[10];
        Emirate: Text;
    begin
        if not IsExportDoc then
            exit;
        SetContext(DocumentTableNo, DocumentSystemId);

        if Helper.TrimText(TempSalesHeader."Ship-to Address" + TempSalesHeader."Ship-to Address 2" + TempSalesHeader."Ship-to City") = '' then
            exit;

        if Helper.TrimText(TempSalesHeader."Ship-to Address" + TempSalesHeader."Ship-to Address 2") = '' then
            Conditional(Errors, DocumentLbl, 'Ship-to Address', 'IBT-075', 'this is an export', 'Fill the Ship-to address on the document.');
        if Helper.TrimText(TempSalesHeader."Ship-to City") = '' then
            Conditional(Errors, DocumentLbl, 'Ship-to City', 'IBT-077', 'this is an export', 'Fill Ship-to City on the document.');
        if TempSalesHeader."Ship-to Country/Region Code" = '' then begin
            Conditional(Errors, DocumentLbl, 'Ship-to Country/Region Code', 'IBT-080', 'this is an export', 'Fill Ship-to Country/Region Code on the document.');
            exit;
        end;

        ShipToCountryISO := Helper.GetCountryISO(TempSalesHeader."Ship-to Country/Region Code");
        if ShipToCountryISO = 'AE' then begin
            Emirate := Helper.GetShipToSubdivision(TempSalesHeader);
            if Emirate = '' then
                Conditional(Errors, DocumentLbl, 'Ship-to Emirate (County)', 'IBT-079', 'this is an export (IBR-152-AE)', 'Choose the emirate in Ship-to County on the document.');
        end else
            if Helper.GetShipToSubdivision(TempSalesHeader) = '' then
                Conditional(Errors, DocumentLbl, 'Ship-to City', 'IBT-079', 'this is an export (IBR-152-AE); outside the UAE the City is sent as the country subdivision', 'Fill Ship-to City on the document, the ship-to address or the customer card.');
    end;

    local procedure CheckCurrency(var TempSalesHeader: Record "Sales Header" temporary; var Errors: List of [Text])
    var
        Currency: Record Currency;
        Rate: Decimal;
    begin
        SetContext(DocumentTableNo, DocumentSystemId);
        if TempSalesHeader."Currency Code" <> '' then begin
            if not Currency.Get(TempSalesHeader."Currency Code") then
                exit;
            SetContext(Database::Currency, Currency.SystemId);
            if Currency."ISO Code" = '' then begin
                Mandatory(Errors, DocumentLbl, StrSubstNo(CurrencyISOCodeLbl, TempSalesHeader."Currency Code"), 'IBT-005', 'Fill ISO Code on the Currencies page.');
                exit;
            end;
            SetContext(DocumentTableNo, DocumentSystemId);
            if TempSalesHeader."Currency Factor" = 0 then begin
                Conditional(Errors, DocumentLbl, 'Currency Factor', 'BTAE-04', 'the document is in a foreign currency', 'Check the exchange rates of the currency for the posting date.');
                exit;
            end;
        end;

        if Helper.GetDocumentCurrencyISO(TempSalesHeader."Currency Code") <> Helper.GetTaxCurrencyISO() then
            if not Helper.TryGetAEDRate(TempSalesHeader."Currency Code", TempSalesHeader."Currency Factor", TempSalesHeader."Posting Date", Rate) then begin
                if Currency.Get(Helper.GetTaxCurrencyCode()) then
                    SetContext(Database::Currency, Currency.SystemId);
                Conditional(Errors, DocumentLbl, StrSubstNo(ExchangeRateLbl, Helper.GetTaxCurrencyCode(), TempSalesHeader."Posting Date"), 'BTAE-04 / IBT-006',
                    'the document is not in AED, so AED amounts must be reported', 'Add an AED rate in Currency Exchange Rates with a Starting Date on or before the posting date.');
                SetContext(DocumentTableNo, DocumentSystemId);
            end;
    end;

    local procedure CheckPayment(var TempSalesHeader: Record "Sales Header" temporary; var Errors: List of [Text])
    var
        PaymentMethod: Record "Payment Method";
        BankAccount: Record "Bank Account";
        CompanyInformation: Record "Company Information";
        PaymentMeansCode: Text;
        IBAN: Text;
    begin
        SetContext(DocumentTableNo, DocumentSystemId);

        if AmountDue <= 0 then
            exit;

        if TempSalesHeader."Due Date" = 0D then
            Mandatory(Errors, DocumentLbl, 'Due Date', 'IBT-009', 'Set Payment Terms Code on the document (or customer) so the Due Date is calculated.');

        if TempSalesHeader."Payment Method Code" = '' then begin
            Mandatory(Errors, DocumentLbl, 'Payment Method Code', 'IBT-081', 'Choose a Payment Method on the document, or set a default on the customer card.');
            exit;
        end;

        PaymentMeansCode := Helper.GetPaymentMeansCode(TempSalesHeader."Payment Method Code");
        if PaymentMeansCode = '' then begin
            if PaymentMethod.Get(TempSalesHeader."Payment Method Code") then
                SetContext(Database::"Payment Method", PaymentMethod.SystemId);
            Mandatory(Errors, StrSubstNo(PaymentMethodLbl, TempSalesHeader."Payment Method Code"), 'Payment Means Code', 'IBT-081', 'Choose the Payment Means Code on the Payment Methods page (30 = credit transfer).');
            SetContext(DocumentTableNo, DocumentSystemId);
            exit;
        end;

        if PaymentMeansCode <> 'CREDIT_TRANSFER' then
            exit;
        if (TempSalesHeader."Company Bank Account Code" <> '') and BankAccount.Get(TempSalesHeader."Company Bank Account Code") then begin
            IBAN := BankAccount.IBAN;
            SetContext(Database::"Bank Account", BankAccount.SystemId);
        end else
            if CompanyInformation.Get() then begin
                IBAN := CompanyInformation.IBAN;
                SetContext(Database::"Company Information", CompanyInformation.SystemId);
            end;
        if Helper.TrimText(IBAN) = '' then
            Conditional(Errors, DocumentLbl, 'Payee IBAN', 'IBT-084', 'the payment means is credit transfer', 'Fill IBAN on the Company Bank Account used on the document, or on Company Information.');
        SetContext(DocumentTableNo, DocumentSystemId);
    end;

    local procedure CheckCreditMemo(var TempSalesHeader: Record "Sales Header" temporary; var Errors: List of [Text])
    var
        ReasonCode: Record "Reason Code";
    begin
        SetContext(DocumentTableNo, DocumentSystemId);
        if TempSalesHeader."Reason Code" = '' then
            Mandatory(Errors, DocumentLbl, 'Reason Code', 'BTAE-03', 'Choose a Reason Code on the credit memo.')
        else
            if Helper.GetCreditNoteReason(TempSalesHeader."Reason Code") = '' then begin
                if ReasonCode.Get(TempSalesHeader."Reason Code") then
                    SetContext(Database::"Reason Code", ReasonCode.SystemId);
                Mandatory(Errors, StrSubstNo(ReasonCodeLbl, TempSalesHeader."Reason Code"), 'Credit Note Reason', 'BTAE-03', 'Choose the Credit Note Reason on the Reason Codes page.');
                SetContext(DocumentTableNo, DocumentSystemId);
            end;

        if (TempSalesHeader."Applies-to Doc. No." = '') and not IsVolumeDiscount then
            Conditional(Errors, DocumentLbl, 'Applies-to Doc. No. (original invoice)', 'IBT-025', 'a credit note must reference the invoice it corrects (only a volume discount may omit it)', 'Set Applies-to Doc. Type = Invoice and choose the posted invoice.');
    end;

    local procedure CheckPeriod(var TempSalesHeader: Record "Sales Header" temporary; var Errors: List of [Text])
    begin
        if (TempSalesHeader."I2I Invoice Period Start Date" = 0D) and (TempSalesHeader."I2I Invoice Period End Date" = 0D) and
           (TempSalesHeader."I2I Billing Frequency" = '')
        then
            exit;

        SetContext(DocumentTableNo, DocumentSystemId);
        if (TempSalesHeader."I2I Invoice Period Start Date" = 0D) and (TempSalesHeader."I2I Invoice Period End Date" <> 0D) then
            Conditional(Errors, DocumentLbl, 'Invoice Period Start Date', 'IBT-073', 'an Invoice Period End Date is filled', 'Fill both dates or neither.');
        if (TempSalesHeader."I2I Invoice Period Start Date" <> 0D) and (TempSalesHeader."I2I Invoice Period End Date" = 0D) then
            Conditional(Errors, DocumentLbl, 'Invoice Period End Date', 'IBT-074', 'an Invoice Period Start Date is filled', 'Fill both dates or neither.');
    end;

    // Validate E-Invoice and posting: the Transaction Type must be filled and must match the document (all checks,
    // both ways), so a document whose Billing Frequency or lines changed after the type was chosen is still caught.
    local procedure CheckTransactionType(var TempSalesHeader: Record "Sales Header" temporary; var Errors: List of [Text])
    var
        TransactionType: Record "Transaction Type";
        Problems: Text;
    begin
        SetContext(DocumentTableNo, DocumentSystemId);
        if TempSalesHeader."Transaction Type" = '' then begin
            Mandatory(Errors, DocumentLbl, 'Transaction Type', 'BTAE-02', StrSubstNo(ChooseTransactionTypeLbl, SuggestTransactionType('00000000')));
            exit;
        end;
        if not TransactionType.Get(TempSalesHeader."Transaction Type") then
            exit;
        Problems := GetChoiceProblems(TransactionType, true);
        if Problems <> '' then
            AddError(Errors, DocumentLbl + ': ' + TransactionTypeProblemText(TransactionType, Problems));
    end;

    // Called when the user selects a Transaction Type, or changes the Billing Frequency, on a sales document.
    // Checks Export, Free Trade Zone and Continuous Supply; Out of Scope only once the document has lines.
    // Returns the message to show when the choice is wrong ('' when it is fine); the caller clears the field.
    procedure CheckTransactionTypeChoice(SalesHeader: Record "Sales Header"): Text
    var
        TempSalesHeader: Record "Sales Header" temporary;
        TempSalesLine: Record "Sales Line" temporary;
        TransactionType: Record "Transaction Type";
        Problems: Text;
    begin
        if SalesHeader."Transaction Type" = '' then
            exit('');
        if not Helper.IsEInvoicingActive(SalesHeader."Posting Date") then
            exit('');
        if not TransactionType.Get(SalesHeader."Transaction Type") then
            exit('');

        ResetTracking();
        Helper.CopySalesDocument(SalesHeader, TempSalesHeader, TempSalesLine);
        BuildProfile(TempSalesHeader, TempSalesLine, SalesHeader."Document Type" in [SalesHeader."Document Type"::"Credit Memo", SalesHeader."Document Type"::"Return Order"]);

        Problems := GetChoiceProblems(TransactionType, false);
        if Problems = '' then
            exit('');
        exit(TransactionTypeProblemText(TransactionType, Problems) + ' ' + TransactionTypeClearedLbl);
    end;

    local procedure CountLineForTransactionType(var TempSalesLine: Record "Sales Line" temporary; TaxCategory: Code[10])
    begin
        if TaxCategory <> 'Z' then begin
            NotZeroRatedLineCount += 1;
            if FirstNotZeroRatedLineNo = 0 then
                FirstNotZeroRatedLineNo := TempSalesLine."Line No.";
        end;
        if not Helper.IsGoodsLine(TempSalesLine) then begin
            ServiceLineCount += 1;
            if FirstServiceLineNo = 0 then
                FirstServiceLineNo := TempSalesLine."Line No.";
        end;
        if (TempSalesLine."VAT %" <> 0) or (TempSalesLine."Amount Including VAT" - TempSalesLine.Amount <> 0) then begin
            VATLineCount += 1;
            if FirstVATLineNo = 0 then
                FirstVATLineNo := TempSalesLine."Line No.";
        end;
    end;

    // The Transaction Type rules (Modifier based validations sheet). Uses the document profile (BuildProfile).
    // FullCheck = Validate E-Invoice / posting. Without it (the user picks the type on the page) the rules that depend
    // on fields usually filled later (invoicing period, Billing Frequency) are left for Validate E-Invoice / posting,
    // so the user is not stuck; line rules run only once the document has lines.
    local procedure GetChoiceProblems(TransactionType: Record "Transaction Type"; FullCheck: Boolean) Problems: Text
    var
        Flags: Text;
        HasExport: Boolean;
        HasFreeZone: Boolean;
        HasContinuous: Boolean;
        HasOutOfScope: Boolean;
    begin
        Flags := Helper.GetTransactionFlags(TransactionType);
        HasExport := CopyStr(Flags, 8, 1) = '1';
        HasFreeZone := CopyStr(Flags, 1, 1) = '1';
        HasContinuous := CopyStr(Flags, 5, 1) = '1';
        HasOutOfScope := TransactionType."I2I Out of Scope";

        // Standard / Out of Scope (rules 1-4, 12, 23-27): all lines E and/or O = Out of Scope (480), any S or Z line = Standard (380).
        if ReportableLineCount > 0 then
            AddChoiceProblem(Problems, HasOutOfScope, IsOutOfScopeDoc, OutOfScopeNeededLbl, OutOfScopeNotNeededLbl);
        if HasOutOfScope then begin
            // Rule 28: no VAT on an out-of-scope invoice.
            if VATLineCount > 0 then
                AddProblem(Problems, StrSubstNo(OutOfScopeVATLbl, FirstVATLineNo));
            // Rules 21 / 29: export cannot be out of scope.
            if HasExport then
                AddProblem(Problems, ExportOutOfScopeLbl);
        end;

        // Export (rules 5, 17-20; rule 22: no UAE TRN needed for a foreign buyer).
        if HasExport then begin
            if ShipToCountryBlank then
                AddProblem(Problems, ExportNoShipToLbl)
            else
                if not ShipToIsForeign then
                    AddProblem(Problems, ExportShipToUAELbl);
            if not BuyerIsForeign then
                AddProblem(Problems, ExportCustomerUAELbl);
            if NotZeroRatedLineCount > 0 then
                AddProblem(Problems, StrSubstNo(ExportNotZeroRatedLbl, FirstNotZeroRatedLineNo));
        end;

        // Free Trade Zone (rules 6, 13, 15; 14 and 16 not checked yet).
        if HasFreeZone then begin
            if ServiceLineCount > 0 then
                AddProblem(Problems, StrSubstNo(FreeZoneServiceLbl, FirstServiceLineNo));
            if not HasBeneficiaryID then
                AddProblem(Problems, FreeZoneBeneficiaryLbl);
        end;

        // Continuous Supply (rules 7-11). A filled Billing Frequency always needs a continuous-supply type.
        if FullCheck or IsContinuousSupplyDoc then
            AddChoiceProblem(Problems, HasContinuous, IsContinuousSupplyDoc, ContinuousNeededLbl, ContinuousNotNeededLbl);
        if HasContinuous and FullCheck then begin
            if PeriodStartDate = 0D then
                AddProblem(Problems, ContinuousStartDateLbl);
            if PeriodEndDate = 0D then
                AddProblem(Problems, ContinuousEndDateLbl);
            if (PeriodStartDate <> 0D) and (PeriodEndDate <> 0D) and (PeriodEndDate < PeriodStartDate) then
                AddProblem(Problems, ContinuousDatesLbl);
            if (BillingFrequencyValue = 'OTHERS') and (BillingFrequencyNote = '') then
                AddProblem(Problems, ContinuousOthersNoteLbl);
        end;
    end;

    // When the suggested type is the one already chosen, the type is right and only document fields are missing.
    local procedure TransactionTypeProblemText(TransactionType: Record "Transaction Type"; Problems: Text): Text
    var
        Suggestion: Text;
    begin
        Suggestion := SuggestTransactionType(Helper.GetTransactionFlags(TransactionType));
        if Suggestion = TransactionType.Code then
            exit(StrSubstNo(TransactionTypeIncompleteErr, TransactionType.Code, Problems));
        exit(StrSubstNo(TransactionTypeMismatchErr, TransactionType.Code, Problems, Suggestion));
    end;

    local procedure AddProblem(var Problems: Text; Problem: Text)
    begin
        if Problems <> '' then
            Problems += '; ';
        Problems += Problem;
    end;

    local procedure AddChoiceProblem(var Problems: Text; TypeHasIt: Boolean; DocumentNeedsIt: Boolean; NeededText: Text; NotNeededText: Text)
    begin
        if TypeHasIt = DocumentNeedsIt then
            exit;
        if Problems <> '' then
            Problems += '; ';
        if DocumentNeedsIt then
            Problems += NeededText
        else
            Problems += NotNeededText;
    end;

    // The Transaction Type that fits this document: the user's choice, corrected by the rules above.
    local procedure SuggestTransactionType(ChosenFlags: Text): Text
    var
        TransactionType: Record "Transaction Type";
        ExpectedFlags: Text;
    begin
        ExpectedFlags := ChosenFlags;
        if not Helper.IsValidTransactionFlags(ExpectedFlags) then
            ExpectedFlags := '00000000';
        SetFlag(ExpectedFlags, 1, (CopyStr(ExpectedFlags, 1, 1) = '1') and (ServiceLineCount = 0) and not IsOutOfScopeDoc);
        SetFlag(ExpectedFlags, 5, IsContinuousSupplyDoc);
        SetFlag(ExpectedFlags, 8, BuyerIsForeign and ShipToIsForeign and not IsOutOfScopeDoc and (NotZeroRatedLineCount = 0));
        if TransactionType.FindSet() then
            repeat
                if (Helper.GetTransactionFlags(TransactionType) = ExpectedFlags) and (TransactionType."I2I Out of Scope" = IsOutOfScopeDoc) then
                    exit(TransactionType.Code);
            until TransactionType.Next() = 0;

        if IsOutOfScopeDoc then
            exit(StrSubstNo(NoMatchingOutOfScopeTypeLbl, ExpectedFlags));
        exit(StrSubstNo(NoMatchingTypeLbl, ExpectedFlags));
    end;

    local procedure SetFlag(var Flags: Text; Position: Integer; FlagOn: Boolean)
    var
        FlagText: Text[1];
    begin
        if FlagOn then
            FlagText := '1'
        else
            FlagText := '0';
        Flags := CopyStr(Flags, 1, Position - 1) + FlagText + CopyStr(Flags, Position + 1);
    end;

    local procedure CheckLine(var TempSalesLine: Record "Sales Line" temporary; var Errors: List of [Text])
    var
        VATPostingSetup: Record "VAT Posting Setup";
        UnitOfMeasure: Record "Unit of Measure";
        Setup: Record "I2I E-Invoice Setup";
        Item: Record Item;
        TaxCategory: Code[10];
        Subject: Text;
        SetupKey: Text;
        FirstLine: Text;
    begin
        CurrentLineNo := TempSalesLine."Line No.";
        SetLineContext(TempSalesLine);
        Subject := StrSubstNo(LineLbl, TempSalesLine."Line No.");
        FirstLine := StrSubstNo(FirstLineLbl, TempSalesLine."Line No.");

        if not Helper.IsSupportedLineType(TempSalesLine) then
            exit;

        if Helper.TrimText(TempSalesLine.Description) = '' then
            Mandatory(Errors, Subject, 'Description (item name)', 'IBT-153', 'Fill Description on the line.');

        if Helper.GetLineUnitCode(TempSalesLine) = '' then
            if TempSalesLine.Type = TempSalesLine.Type::"G/L Account" then begin
                if ReportOnce('UOM|DEFAULT') then begin
                    if Setup.Get() then
                        SetContext(Database::"I2I E-Invoice Setup", Setup.SystemId);
                    Mandatory(Errors, EInvoiceSetupLbl + FirstLine, 'Default Unit Code', 'IBT-130', 'G/L Account lines use it. Set it to C62 on E-Invoice Setup.');
                    SetLineContext(TempSalesLine);
                end;
            end else
                if TempSalesLine."Unit of Measure Code" = '' then
                    Mandatory(Errors, Subject, 'Unit of Measure Code', 'IBT-130', 'Fill Unit of Measure Code on the line.')
                else
                    if ReportOnce('UOM|' + TempSalesLine."Unit of Measure Code") then begin
                        if UnitOfMeasure.Get(TempSalesLine."Unit of Measure Code") then
                            SetContext(Database::"Unit of Measure", UnitOfMeasure.SystemId);
                        Mandatory(Errors, StrSubstNo(UnitOfMeasureLbl, TempSalesLine."Unit of Measure Code") + FirstLine, 'International Standard Code', 'IBT-130', 'Fill it on the Units of Measure page, or set Default Unit Code (C62) on E-Invoice Setup.');
                        SetLineContext(TempSalesLine);
                    end;

        SetupKey := StrSubstNo(VATPostingSetupLbl, TempSalesLine."VAT Bus. Posting Group", TempSalesLine."VAT Prod. Posting Group");
        if not VATPostingSetup.Get(TempSalesLine."VAT Bus. Posting Group", TempSalesLine."VAT Prod. Posting Group") then begin
            if ReportOnce('VAT|' + SetupKey) then
                Mandatory(Errors, SetupKey + FirstLine, 'Setup record', 'IBT-151', 'Create this VAT Posting Setup with a Tax Category.');
        end else begin
            SetContext(Database::"VAT Posting Setup", VATPostingSetup.SystemId);
            TaxCategory := Helper.GetTaxCategory(TempSalesLine);
            if TaxCategory = '' then begin
                if ReportOnce('VAT|' + SetupKey) then
                    Mandatory(Errors, SetupKey + FirstLine, 'Tax Category', 'IBT-151', 'Fill Tax Category: S (standard), Z (zero-rated), E (exempt) or O (out of scope).');
            end else
                if TaxCategory = 'E' then
                    CheckLineTaxCategory(TempSalesLine, SetupKey, FirstLine, Errors);
        end;
        SetLineContext(TempSalesLine);

        if Helper.IsGoodsLine(TempSalesLine) and (Helper.GetHSCode(TempSalesLine) = '') then
            if ReportOnce('HS|' + TempSalesLine."No.") then begin
                if Item.Get(TempSalesLine."No.") then
                    SetContext(Database::Item, Item.SystemId);
                Conditional(Errors, StrSubstNo(ItemLbl, TempSalesLine."No.") + FirstLine, 'Tariff No. (HS code)', 'IBT-158', 'the item is goods (Type = Inventory)', 'Fill Tariff No. on the item card.');
                SetLineContext(TempSalesLine);
            end;
    end;

    local procedure CheckLineTaxCategory(var TempSalesLine: Record "Sales Line" temporary; SetupKey: Text; FirstLine: Text; var Errors: List of [Text])
    var
        ClauseCode: Text;
        ClauseText: Text;
    begin
        Helper.GetVATClause(TempSalesLine, ClauseCode, ClauseText);
        if ClauseText = '' then begin
            if ReportOnce('CLAUSE|' + SetupKey) then
                Conditional(Errors, SetupKey + FirstLine, 'VAT Clause (exemption reason text)', 'IBT-185', 'the Tax Category is E (exempt)', 'Assign a VAT Clause with a Description to this VAT Posting Setup.');
        end else
            if ClauseCode = '' then
                if ReportOnce('CLAUSE|' + SetupKey) then
                    Conditional(Errors, SetupKey + FirstLine, 'Exemption Reason Code', 'IBT-186', 'the Tax Category is E (exempt)', 'Choose the Exemption Reason Code on the VAT Clauses page.');
    end;

    local procedure Mandatory(var Errors: List of [Text]; Subject: Text; FieldName: Text; PintId: Text; HowToFix: Text)
    begin
        AddError(Errors, StrSubstNo(MandatoryErr, Subject, FieldName, PintId, HowToFix));
    end;

    local procedure Conditional(var Errors: List of [Text]; Subject: Text; FieldName: Text; PintId: Text; Condition: Text; HowToFix: Text)
    begin
        AddError(Errors, StrSubstNo(ConditionalErr, Subject, FieldName, PintId, Condition, HowToFix));
    end;

    local procedure AddError(var Errors: List of [Text]; ErrorText: Text)
    begin
        Errors.Add(ErrorText);
        ErrorLineNos.Add(CurrentLineNo);
        ErrorTableNos.Add(ContextTableNo);
        ErrorSystemIds.Add(ContextSystemId);
    end;

    local procedure ReportOnce(KeyText: Text): Boolean
    begin
        if ReportedKeys.Contains(KeyText) then
            exit(false);
        ReportedKeys.Add(KeyText);
        exit(true);
    end;

    local procedure ExportAware(DomesticHint: Text; ExportHint: Text): Text
    begin
        if IsExportDoc then
            exit(ExportHint);
        exit(DomesticHint);
    end;

    local procedure ResetTracking()
    begin
        Clear(ErrorLineNos);
        Clear(ErrorTableNos);
        Clear(ErrorSystemIds);
        Clear(ReportedKeys);
        CurrentLineNo := 0;
        ContextTableNo := 0;
        Clear(ContextSystemId);
        DocumentTableNo := 0;
        Clear(DocumentSystemId);
        IsCreditMemoDoc := false;
        IsExportDoc := false;
        IsOutOfScopeDoc := false;
        IsContinuousSupplyDoc := false;
        IsVolumeDiscount := false;
        UsesGenericBuyerID := false;
        BuyerCountryISO := '';
        AmountDue := 0;
        ReportableLineCount := 0;
        BuyerIsForeign := false;
        IsExportTypeDoc := false;
        ShipToCountryBlank := false;
        ShipToIsForeign := false;
        HasBeneficiaryID := false;
        NotZeroRatedLineCount := 0;
        ServiceLineCount := 0;
        VATLineCount := 0;
    end;

    local procedure SetContext(TableNo: Integer; SystemId: Guid)
    begin
        ContextTableNo := TableNo;
        ContextSystemId := SystemId;
    end;

    local procedure SetDocumentContext(TableNo: Integer; SystemId: Guid)
    begin
        DocumentTableNo := TableNo;
        DocumentSystemId := SystemId;
        SetContext(TableNo, SystemId);
    end;

    local procedure SetLineContext(var TempSalesLine: Record "Sales Line" temporary)
    var
        SalesInvoiceLine: Record "Sales Invoice Line";
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
        SalesLine: Record "Sales Line";
    begin
        case DocumentTableNo of
            Database::"Sales Invoice Header":
                if SalesInvoiceLine.Get(TempSalesLine."Document No.", TempSalesLine."Line No.") then
                    SetContext(Database::"Sales Invoice Line", SalesInvoiceLine.SystemId);
            Database::"Sales Cr.Memo Header":
                if SalesCrMemoLine.Get(TempSalesLine."Document No.", TempSalesLine."Line No.") then
                    SetContext(Database::"Sales Cr.Memo Line", SalesCrMemoLine.SystemId);
            Database::"Sales Header":
                if SalesLine.Get(TempSalesLine."Document Type", TempSalesLine."Document No.", TempSalesLine."Line No.") then
                    SetContext(Database::"Sales Line", SalesLine.SystemId);
        end;
    end;
}
