codeunit 50212 "I2I E-Inv. Data Helper"
{

    procedure CopyPostedInvoice(SalesInvoiceHeader: Record "Sales Invoice Header"; var TempSalesHeader: Record "Sales Header" temporary; var TempSalesLine: Record "Sales Line" temporary)
    var
        SalesInvoiceLine: Record "Sales Invoice Line";
    begin
        ClearBuffers(TempSalesHeader, TempSalesLine);
        TempSalesHeader.Init();
        TempSalesHeader.TransferFields(SalesInvoiceHeader, false);
        TempSalesHeader."Document Type" := TempSalesHeader."Document Type"::Invoice;
        TempSalesHeader."No." := SalesInvoiceHeader."No.";
        TempSalesHeader.Insert(false);

        SalesInvoiceLine.SetRange("Document No.", SalesInvoiceHeader."No.");
        if SalesInvoiceLine.FindSet() then
            repeat
                TempSalesLine.Init();
                TempSalesLine.TransferFields(SalesInvoiceLine, false);
                TempSalesLine."Document Type" := TempSalesHeader."Document Type";
                TempSalesLine."Document No." := SalesInvoiceLine."Document No.";
                TempSalesLine."Line No." := SalesInvoiceLine."Line No.";
                TempSalesLine.Insert(false);
            until SalesInvoiceLine.Next() = 0;
    end;

    procedure CopyPostedCreditMemo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"; var TempSalesHeader: Record "Sales Header" temporary; var TempSalesLine: Record "Sales Line" temporary)
    var
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
    begin
        ClearBuffers(TempSalesHeader, TempSalesLine);
        TempSalesHeader.Init();
        TempSalesHeader.TransferFields(SalesCrMemoHeader, false);
        TempSalesHeader."Document Type" := TempSalesHeader."Document Type"::"Credit Memo";
        TempSalesHeader."No." := SalesCrMemoHeader."No.";
        TempSalesHeader.Insert(false);

        SalesCrMemoLine.SetRange("Document No.", SalesCrMemoHeader."No.");
        if SalesCrMemoLine.FindSet() then
            repeat
                TempSalesLine.Init();
                TempSalesLine.TransferFields(SalesCrMemoLine, false);
                TempSalesLine."Document Type" := TempSalesHeader."Document Type";
                TempSalesLine."Document No." := SalesCrMemoLine."Document No.";
                TempSalesLine."Line No." := SalesCrMemoLine."Line No.";
                TempSalesLine.Insert(false);
            until SalesCrMemoLine.Next() = 0;
    end;

    procedure CopySalesDocument(SalesHeader: Record "Sales Header"; var TempSalesHeader: Record "Sales Header" temporary; var TempSalesLine: Record "Sales Line" temporary)
    var
        SalesLine: Record "Sales Line";
    begin
        ClearBuffers(TempSalesHeader, TempSalesLine);
        TempSalesHeader.Init();
        TempSalesHeader.TransferFields(SalesHeader);
        TempSalesHeader.Insert(false);

        SalesLine.SetRange("Document Type", SalesHeader."Document Type");
        SalesLine.SetRange("Document No.", SalesHeader."No.");
        if SalesHeader."Document Type" in [SalesHeader."Document Type"::Order, SalesHeader."Document Type"::"Return Order"] then
            SalesLine.SetFilter("Qty. to Invoice", '<>0');
        if SalesLine.FindSet() then
            repeat
                TempSalesLine.Init();
                TempSalesLine.TransferFields(SalesLine);
                TempSalesLine.Insert(false);
            until SalesLine.Next() = 0;
    end;

    local procedure ClearBuffers(var TempSalesHeader: Record "Sales Header" temporary; var TempSalesLine: Record "Sales Line" temporary)
    begin
        TempSalesHeader.Reset();
        TempSalesHeader.DeleteAll();
        TempSalesLine.Reset();
        TempSalesLine.DeleteAll();
    end;

    procedure IsReportableLine(SalesLine: Record "Sales Line"): Boolean
    begin
        if SalesLine.Type = SalesLine.Type::" " then
            exit(false);
        exit((SalesLine.Quantity <> 0) or (SalesLine."Amount Including VAT" <> 0));
    end;

    procedure IsSupportedLineType(SalesLine: Record "Sales Line"): Boolean
    begin
        exit(SalesLine.Type in [SalesLine.Type::"G/L Account", SalesLine.Type::Item, SalesLine.Type::Resource, SalesLine.Type::"Charge (Item)"]);
    end;

    procedure IsGoodsLine(SalesLine: Record "Sales Line"): Boolean
    var
        Item: Record Item;
    begin
        if SalesLine.Type <> SalesLine.Type::Item then
            exit(false);
        if not Item.Get(SalesLine."No.") then
            exit(false);
        exit(Item.Type = Item.Type::Inventory);
    end;

    procedure GetItemTypeText(SalesLine: Record "Sales Line"): Text
    begin
        if IsGoodsLine(SalesLine) then
            exit('Goods');
        exit('Services');
    end;

    procedure GetSACCode(SalesLine: Record "Sales Line"): Code[20]
    var
        GLAccount: Record "G/L Account";
        Item: Record Item;
    begin
        case SalesLine.Type of
            SalesLine.Type::"G/L Account":
                if GLAccount.Get(SalesLine."No.") then
                    exit(GLAccount."I2I SAC Code");
            SalesLine.Type::Item:
                if Item.Get(SalesLine."No.") then
                    exit(Item."I2I SAC Code");
        end;
        exit('');
    end;

    procedure GetSACScheme(): Code[10]
    var
        CompanyInformation: Record "Company Information";
    begin
        if CompanyInformation.Get() then
            if CompanyInformation."I2I SAC Scheme" <> '' then
                exit(CompanyInformation."I2I SAC Scheme");
        exit('SAC');
    end;

    procedure GetHSCode(SalesLine: Record "Sales Line"): Text
    var
        Item: Record Item;
    begin
        if SalesLine.Type <> SalesLine.Type::Item then
            exit('');
        if not Item.Get(SalesLine."No.") then
            exit('');
        exit(DelChr(Item."Tariff No.", '=', '. '));
    end;

    procedure GetUnitCode(UnitOfMeasureCode: Code[10]): Text
    var
        UnitOfMeasure: Record "Unit of Measure";
    begin
        if (UnitOfMeasureCode <> '') and UnitOfMeasure.Get(UnitOfMeasureCode) then
            if UnitOfMeasure."International Standard Code" <> '' then
                exit(UnitOfMeasure."International Standard Code");

        exit(GetDefaultUnitCode());
    end;

    procedure GetLineUnitCode(SalesLine: Record "Sales Line"): Text
    begin
        if SalesLine.Type = SalesLine.Type::"G/L Account" then
            exit(GetDefaultUnitCode());

        exit(GetUnitCode(SalesLine."Unit of Measure Code"));
    end;

    procedure GetDefaultUnitCode(): Text
    var
        UnitOfMeasure: Record "Unit of Measure";
    begin
        if TryGetDefaultUnitOfMeasure(UnitOfMeasure) then
            exit(UnitOfMeasure."International Standard Code");

        exit('');
    end;

    procedure GetDefaultUnitOfMeasureCode(): Code[10]
    var
        UnitOfMeasure: Record "Unit of Measure";
    begin
        if TryGetDefaultUnitOfMeasure(UnitOfMeasure) then
            exit(UnitOfMeasure.Code);

        exit('');
    end;

    local procedure TryGetDefaultUnitOfMeasure(var UnitOfMeasure: Record "Unit of Measure"): Boolean
    var
        Setup: Record "I2I E-Invoice Setup";
        DefaultUnitCode: Code[10];
    begin
        if not Setup.Get() then
            exit(false);

        DefaultUnitCode := Setup."I2I Default Unit Code";
        if DefaultUnitCode = '' then
            exit(false);

        if UnitOfMeasure.Get(DefaultUnitCode) then
            exit(true);

        UnitOfMeasure.SetRange("International Standard Code", DefaultUnitCode);
        exit(UnitOfMeasure.FindFirst());
    end;

    procedure GetTaxCategory(SalesLine: Record "Sales Line"): Code[10]
    var
        VATPostingSetup: Record "VAT Posting Setup";
    begin
        if not VATPostingSetup.Get(SalesLine."VAT Bus. Posting Group", SalesLine."VAT Prod. Posting Group") then
            exit('');
        exit(UpperCase(VATPostingSetup."Tax Category"));
    end;

    procedure GetVATClause(SalesLine: Record "Sales Line"; var ClauseCode: Text; var ClauseText: Text)
    var
        VATPostingSetup: Record "VAT Posting Setup";
        VATClause: Record "VAT Clause";
    begin
        ClauseCode := '';
        ClauseText := '';
        if not VATPostingSetup.Get(SalesLine."VAT Bus. Posting Group", SalesLine."VAT Prod. Posting Group") then
            exit;
        if VATPostingSetup."VAT Clause Code" = '' then
            exit;
        if not VATClause.Get(VATPostingSetup."VAT Clause Code") then
            exit;
        // Reason text (IBT-185) is the readable Description; the code is only used when no Description is filled.
        ClauseText := VATClause.Description;
        if ClauseText = '' then
            ClauseText := VATClause.Code;
        case VATClause."I2I Exemption Reason Code" of
            VATClause."I2I Exemption Reason Code"::CERTAIN_FINANCIAL_SERVICES:
                ClauseCode := 'CERTAIN_FINANCIAL_SERVICES';
            VATClause."I2I Exemption Reason Code"::RESIDENTIAL_UNITS:
                ClauseCode := 'RESIDENTIAL_UNITS';
            VATClause."I2I Exemption Reason Code"::BARE_LAND:
                ClauseCode := 'BARE_LAND';
            VATClause."I2I Exemption Reason Code"::LOCAL_PASSENGER_TRANSPORT:
                ClauseCode := 'LOCAL_PASSENGER_TRANSPORT';
        end;
    end;

    procedure CleanTRN(RawTRN: Text): Text
    begin
        exit(DelChr(RawTRN, '=', ' -'));
    end;

    procedure IsValidTRN(RawTRN: Text): Boolean
    var
        TRN: Text;
    begin
        TRN := CleanTRN(RawTRN);
        exit((StrLen(TRN) = 15) and (DelChr(TRN, '=', '0123456789') = ''));
    end;

    procedure GetPeppolID(StoredPeppolID: Text; RawTRN: Text; var Scheme: Text; var ParticipantID: Text): Boolean
    var
        Value: Text;
        Position: Integer;
    begin
        Scheme := '';
        ParticipantID := '';
        Value := DelChr(StoredPeppolID, '<>', ' ');
        if Value <> '' then begin
            Position := StrPos(Value, ':');
            if Position > 1 then begin
                Scheme := CopyStr(Value, 1, Position - 1);
                ParticipantID := CopyStr(Value, Position + 1);
            end else begin
                Scheme := UAEPeppolSchemeTxt;
                ParticipantID := Value;
            end;
        end else
            if IsValidTRN(RawTRN) then begin
                Scheme := UAEPeppolSchemeTxt;
                ParticipantID := CopyStr(CleanTRN(RawTRN), 1, 10);
            end;
        exit(ParticipantID <> '');
    end;

    procedure GetBuyerPeppolID(Customer: Record Customer; IsExport: Boolean; var Scheme: Text; var ParticipantID: Text): Boolean
    begin
        exit(GetPeppolID(GetBuyerPeppolIDSource(Customer, IsExport), '', Scheme, ParticipantID));
    end;

    // Buyer without a Peppol ID of its own: the Exports Peppol ID (0235:9900000099) only for an export (the
    // Transaction Type has Export). Every other buyer, including a foreign buyer that is not an export or is out of
    // scope (only a foreign tax), uses the Domestic Peppol ID (0235:9900000098).
    procedure GetBuyerPeppolIDSource(Customer: Record Customer; IsExport: Boolean): Text
    var
        CompanyInformation: Record "Company Information";
    begin
        if Customer."I2I Peppol ID available" then
            exit(Customer."I2I Peppol ID");
        if not CompanyInformation.Get() then
            exit('');
        if IsExport then
            exit(CompanyInformation."I2I Exports Peppol ID");
        exit(CompanyInformation."I2I Domestic Peppol ID");
    end;

    procedure GetCountryISO(CountryRegionCode: Code[10]): Code[10]
    var
        CountryRegion: Record "Country/Region";
    begin
        if CountryRegionCode = '' then
            exit('');
        if not CountryRegion.Get(CountryRegionCode) then
            exit('');
        exit(CountryRegion."ISO Code");
    end;

    procedure GetEmirate(I2ICounty: Code[20]; StandardCounty: Text): Text
    begin
        if I2ICounty <> '' then
            exit(UpperCase(DelChr(I2ICounty, '<>', ' ')));
        exit(UpperCase(DelChr(StandardCounty, '<>', ' ')));
    end;

    procedure GetSubdivision(I2ICounty: Code[20]; StandardCounty: Text; CountryRegionCode: Code[10]): Text
    var
        Counties: Record "I2I Counties";
    begin
        if GetCountryISO(CountryRegionCode) = 'AE' then
            exit(GetEmirate(I2ICounty, StandardCounty));
        if I2ICounty <> '' then begin
            if Counties.Get(CountryRegionCode, I2ICounty) then
                if TrimText(Counties."I2I County Name") <> '' then
                    exit(TrimText(Counties."I2I County Name"));
            exit(I2ICounty);
        end;
        exit(TrimText(StandardCounty));
    end;

    local procedure IsUAE(CountryRegionCode: Code[10]): Boolean
    begin
        // A blank country is the company's own country (UAE) in BC.
        if CountryRegionCode = '' then
            exit(true);
        exit(GetCountryISO(CountryRegionCode) = 'AE');
    end;

    // Country subdivision of the buyer (IBT-054). UAE: the emirate code. Outside the UAE (export / foreign
    // customer): the City is sent, from the document or else from the customer card.
    procedure GetBuyerSubdivision(SalesHeader: Record "Sales Header"): Text
    var
        Customer: Record Customer;
        Subdivision: Text;
    begin
        if not IsUAE(SalesHeader."Bill-to Country/Region Code") then begin
            if TrimText(SalesHeader."Bill-to City") <> '' then
                exit(TrimText(SalesHeader."Bill-to City"));
            if Customer.Get(SalesHeader."Bill-to Customer No.") then
                if Customer."Country/Region Code" = SalesHeader."Bill-to Country/Region Code" then
                    exit(TrimText(Customer.City));
            exit('');
        end;
        Subdivision := GetSubdivision(SalesHeader."I2I Bill-to County", SalesHeader."Bill-to County", SalesHeader."Bill-to Country/Region Code");
        if Subdivision <> '' then
            exit(Subdivision);
        if Customer.Get(SalesHeader."Bill-to Customer No.") then
            if Customer."Country/Region Code" = SalesHeader."Bill-to Country/Region Code" then
                exit(GetSubdivision(Customer."I2I County", Customer.County, Customer."Country/Region Code"));
        exit('');
    end;

    // Country subdivision of the delivery address (IBT-079). UAE: the emirate code. Outside the UAE: the City,
    // from the document, else the ship-to address, else the customer card.
    procedure GetShipToSubdivision(SalesHeader: Record "Sales Header"): Text
    var
        Customer: Record Customer;
        ShipToAddress: Record "Ship-to Address";
        Subdivision: Text;
    begin
        if not IsUAE(SalesHeader."Ship-to Country/Region Code") then begin
            if TrimText(SalesHeader."Ship-to City") <> '' then
                exit(TrimText(SalesHeader."Ship-to City"));
            if SalesHeader."Ship-to Code" <> '' then begin
                if ShipToAddress.Get(SalesHeader."Sell-to Customer No.", SalesHeader."Ship-to Code") then
                    if ShipToAddress."Country/Region Code" = SalesHeader."Ship-to Country/Region Code" then
                        exit(TrimText(ShipToAddress.City));
                exit('');
            end;
            if Customer.Get(SalesHeader."Sell-to Customer No.") then
                if Customer."Country/Region Code" = SalesHeader."Ship-to Country/Region Code" then
                    exit(TrimText(Customer.City));
            exit('');
        end;
        Subdivision := GetSubdivision(SalesHeader."I2I Ship-to County", SalesHeader."Ship-to County", SalesHeader."Ship-to Country/Region Code");
        if Subdivision <> '' then
            exit(Subdivision);
        if SalesHeader."Ship-to Code" <> '' then begin
            if ShipToAddress.Get(SalesHeader."Sell-to Customer No.", SalesHeader."Ship-to Code") then
                if ShipToAddress."Country/Region Code" = SalesHeader."Ship-to Country/Region Code" then
                    exit(GetSubdivision(ShipToAddress."I2I County", ShipToAddress.County, ShipToAddress."Country/Region Code"));
            exit('');
        end;
        if Customer.Get(SalesHeader."Sell-to Customer No.") then
            if Customer."Country/Region Code" = SalesHeader."Ship-to Country/Region Code" then
                exit(GetSubdivision(Customer."I2I County", Customer.County, Customer."Country/Region Code"));
        exit('');
    end;

    procedure GetTaxScheme(): Code[10]
    var
        CompanyInformation: Record "Company Information";
    begin
        if CompanyInformation.Get() then
            if CompanyInformation."I2I Tax Scheme" <> '' then
                exit(CompanyInformation."I2I Tax Scheme");
        exit('VAT');
    end;

    procedure GetCurrencyISO(CurrencyCode: Code[10]): Code[10]
    var
        Currency: Record Currency;
    begin
        if CurrencyCode = '' then
            exit('');
        if Currency.Get(CurrencyCode) then
            if Currency."ISO Code" <> '' then
                exit(Currency."ISO Code");
        exit(CurrencyCode);
    end;

    procedure GetDocumentCurrencyISO(CurrencyCode: Code[10]): Code[10]
    var
        GeneralLedgerSetup: Record "General Ledger Setup";
    begin
        if CurrencyCode = '' then begin
            GeneralLedgerSetup.Get();
            exit(GetCurrencyISO(GeneralLedgerSetup."LCY Code"));
        end;
        exit(GetCurrencyISO(CurrencyCode));
    end;

    procedure GetTaxCurrencyCode(): Code[10]
    var
        CompanyInformation: Record "Company Information";
    begin
        if CompanyInformation.Get() then
            if CompanyInformation."I2I Tax Currency" <> '' then
                exit(CompanyInformation."I2I Tax Currency");
        exit('AED');
    end;

    procedure GetTaxCurrencyISO(): Code[10]
    begin
        exit(GetCurrencyISO(GetTaxCurrencyCode()));
    end;

    procedure TryGetAEDRate(CurrencyCode: Code[10]; CurrencyFactor: Decimal; PostingDate: Date; var Rate: Decimal): Boolean
    var
        CurrencyExchangeRate: Record "Currency Exchange Rate";
        GeneralLedgerSetup: Record "General Ledger Setup";
        AEDPerLCY: Decimal;
    begin
        Rate := 0;
        GeneralLedgerSetup.Get();
        if GetCurrencyISO(GeneralLedgerSetup."LCY Code") = GetTaxCurrencyISO() then
            AEDPerLCY := 1
        else begin
            CurrencyExchangeRate.SetRange("Currency Code", GetTaxCurrencyCode());
            CurrencyExchangeRate.SetRange("Starting Date", 0D, PostingDate);
            CurrencyExchangeRate.SetRange("Relational Currency Code", '');
            if not CurrencyExchangeRate.FindLast() then
                exit(false);
            if (CurrencyExchangeRate."Exchange Rate Amount" = 0) or (CurrencyExchangeRate."Relational Exch. Rate Amount" = 0) then
                exit(false);
            AEDPerLCY := CurrencyExchangeRate."Exchange Rate Amount" / CurrencyExchangeRate."Relational Exch. Rate Amount";
        end;

        if CurrencyCode = '' then
            Rate := AEDPerLCY
        else begin
            if CurrencyFactor = 0 then
                exit(false);
            Rate := AEDPerLCY / CurrencyFactor;
        end;
        Rate := Round(Rate, 0.000001);
        exit(Rate > 0);
    end;

    procedure ToAED(Amount: Decimal; Rate: Decimal): Decimal
    begin
        exit(Round(Amount * Rate, 0.01));
    end;

    procedure GetPaymentMeansCode(PaymentMethodCode: Code[10]): Text
    var
        PaymentMethod: Record "Payment Method";
    begin
        if PaymentMethodCode = '' then
            exit('');
        if not PaymentMethod.Get(PaymentMethodCode) then
            exit('');
        case PaymentMethod."I2I Payment Means Caption" of
            PaymentMethod."I2I Payment Means Caption"::"10":
                exit('IN_CASH');
            PaymentMethod."I2I Payment Means Caption"::"20":
                exit('CHEQUE');
            PaymentMethod."I2I Payment Means Caption"::"30":
                exit('CREDIT_TRANSFER');
            PaymentMethod."I2I Payment Means Caption"::"49":
                exit('DIRECT_DEBIT');
            PaymentMethod."I2I Payment Means Caption"::"54":
                exit('CREDIT_CARD');
            PaymentMethod."I2I Payment Means Caption"::"55":
                exit('DEBIT_CARD');
            PaymentMethod."I2I Payment Means Caption"::"68":
                exit('ONLINE_PAYMENT_SERVICE');
            PaymentMethod."I2I Payment Means Caption"::"1":
                exit('INSTRUMENT_NOT_DEFINED');
            PaymentMethod."I2I Payment Means Caption"::"21":
                exit('BANKERS_DRAFT');
        end;
        exit('');
    end;

    procedure GetCreditNoteReason(ReasonCodeCode: Code[10]): Text
    var
        ReasonCode: Record "Reason Code";
    begin
        if ReasonCodeCode = '' then
            exit('');
        if not ReasonCode.Get(ReasonCodeCode) then
            exit('');
        case ReasonCode."I2I Credit Note Reason" of
            ReasonCode."I2I Credit Note Reason"::SUPPLY_CANCELLED:
                exit('SUPPLY_CANCELLED');
            ReasonCode."I2I Credit Note Reason"::TAX_TREATMENT_CHANGED:
                exit('TAX_TREATMENT_CHANGED');
            ReasonCode."I2I Credit Note Reason"::CONSIDERATION_ALTERED:
                exit('CONSIDERATION_ALTERED');
            ReasonCode."I2I Credit Note Reason"::GOODS_OR_SERVICES_RETURNED:
                exit('GOODS_OR_SERVICES_RETURNED');
            ReasonCode."I2I Credit Note Reason"::TAX_APPLIED_IN_ERROR:
                exit('TAX_APPLIED_IN_ERROR');
            ReasonCode."I2I Credit Note Reason"::VOLUME_DISCOUNT:
                exit('VOLUME_DISCOUNT');
        end;
        exit('');
    end;

    procedure GetBillingFrequency(BillingFrequencyCode: Code[10]): Text
    var
        BillingFrequencies: Record "I2I Billing Frequencies";
        Value: Text;
    begin
        if BillingFrequencyCode = '' then
            exit('');
        if IsValidBillingFrequency(BillingFrequencyCode) then
            exit(BillingFrequencyCode);
        if BillingFrequencies.Get(BillingFrequencyCode) then begin
            Value := UpperCase(DelChr(BillingFrequencies."I2I Description", '<>', ' '));
            if IsValidBillingFrequency(Value) then
                exit(Value);
        end;
        exit('');
    end;

    local procedure IsValidBillingFrequency(Value: Text): Boolean
    begin
        exit(Value in ['DAILY', 'WEEKLY', 'ONCE_IN_15_DAYS', 'MONTHLY', 'ONCE_IN_45_DAYS', 'ONCE_IN_60_DAYS', 'QUARTERLY', 'HALF_YEARLY', 'YEARLY', 'OTHERS']);
    end;

    procedure DateText(Value: Date): Text
    begin
        exit(Format(Value, 0, '<Year4>-<Month,2>-<Day,2>'));
    end;

    procedure GuidText(Value: Guid): Text
    begin
        exit(LowerCase(DelChr(Format(Value), '=', '{}')));
    end;

    procedure TrimText(Value: Text): Text
    begin
        exit(DelChr(Value, '<>', ' '));
    end;

    procedure GetEnvironmentText(Setup: Record "I2I E-Invoice Setup"): Text
    begin
        if Setup."I2I Environment" = Setup."I2I Environment"::PROD then
            exit('production');
        exit('sandbox');
    end;

    procedure GetPurposeText(Setup: Record "I2I E-Invoice Setup"): Text
    begin
        if Setup."I2I Purpose" = Setup."I2I Purpose"::validate then
            exit('validate');
        exit('invoicing');
    end;

    procedure GetSourceText(Setup: Record "I2I E-Invoice Setup"): Text
    begin
        if TrimText(Setup."I2I Source Name") <> '' then begin
            if TrimText(Setup."I2I Source Version") <> '' then
                exit(TrimText(Setup."I2I Source Name") + ':' + TrimText(Setup."I2I Source Version"));
            exit(TrimText(Setup."I2I Source Name"));
        end;
        if Setup."I2I Source" <> '' then
            exit(Setup."I2I Source");
        exit('aditum-bc:1.0.0');
    end;

    procedure IsEnabled(): Boolean
    var
        Setup: Record "I2I E-Invoice Setup";
    begin
        if not Setup.Get() then
            exit(false);
        exit(Setup."I2I Enabled");
    end;

    procedure IsEInvoicingActive(PostingDate: Date): Boolean
    var
        Setup: Record "I2I E-Invoice Setup";
    begin
        if not Setup.Get() then
            exit(false);
        if not Setup."I2I Enabled" then
            exit(false);
        if Setup.GetScopeStartDate() = 0D then
            exit(false);
        exit(PostingDate >= Setup.GetScopeStartDate());
    end;

    procedure TestDocumentInScope(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20])
    var
        Setup: Record "I2I E-Invoice Setup";
        PostingDate: Date;
    begin
        PostingDate := GetPostedDocumentDate(DocumentType, DocumentNo);
        if IsEInvoicingActive(PostingDate) then
            exit;
        if not Setup.Get() then
            Error(NotActiveErr);
        if (not Setup."I2I Enabled") or (Setup.GetScopeStartDate() = 0D) then
            Error(NotActiveErr);
        if Setup.IsTestingPeriodActive() then
            Error(BeforeTestStartErr, DocumentType, DocumentNo, PostingDate, Setup."I2I Test Start Date");
        Error(BeforeGoLiveErr, DocumentType, DocumentNo, PostingDate, Setup."I2I Go-Live Date");
    end;

    procedure GetPostedDocumentDate(DocumentType: Enum "Sales Document Type"; DocumentNo: Code[20]): Date
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case DocumentType of
            DocumentType::Invoice:
                if SalesInvoiceHeader.Get(DocumentNo) then
                    exit(SalesInvoiceHeader."Posting Date");
            DocumentType::"Credit Memo":
                if SalesCrMemoHeader.Get(DocumentNo) then
                    exit(SalesCrMemoHeader."Posting Date");
        end;
        exit(0D);
    end;

    procedure GetSellerPeppolIDValue(): Text
    var
        CompanyInformation: Record "Company Information";
    begin
        if CompanyInformation.Get() then
            exit(CompanyInformation."I2I Peppol ID");
        exit('');
    end;

    procedure GetSellerRegistrationType(): Code[20]
    var
        CompanyInformation: Record "Company Information";
    begin
        if CompanyInformation.Get() then
            exit(CompanyInformation."I2I Registration Type");
        exit('');
    end;

    procedure GetSellerAuthorityName(): Text
    var
        CompanyInformation: Record "Company Information";
    begin
        if CompanyInformation.Get() then
            exit(CompanyInformation."I2I Trade Lic. Iss. Authority");
        exit('');
    end;

    procedure GetSellerEmirate(): Text
    var
        CompanyInformation: Record "Company Information";
    begin
        if CompanyInformation.Get() then
            exit(GetEmirate(CompanyInformation."I2I County", CompanyInformation.County));
        exit('');
    end;

    procedure GetTransactionTypeModifiers(TransactionTypeCode: Code[10]; var Modifiers: List of [Text])
    var
        TransactionType: Record "Transaction Type";
        Flags: Text;
        Position: Integer;
    begin
        Clear(Modifiers);
        if TransactionTypeCode = '' then
            exit;
        if not TransactionType.Get(TransactionTypeCode) then
            exit;
        Flags := GetTransactionFlags(TransactionType);
        if not IsValidTransactionFlags(Flags) then
            exit;
        for Position := 1 to 8 do
            if CopyStr(Flags, Position, 1) = '1' then
                Modifiers.Add(GetFlagModifier(Position));
        if TransactionType."I2I Out of Scope" then
            Modifiers.Add('out_of_scope');
    end;

    procedure GetTransactionFlags(TransactionType: Record "Transaction Type"): Text
    begin
        if TransactionType."I2I E-Invoicing Code" = '' then
            exit('00000000');
        exit(TransactionType."I2I E-Invoicing Code");
    end;

    procedure IsValidTransactionFlags(Flags: Text): Boolean
    var
        Position: Integer;
    begin
        if StrLen(Flags) <> 8 then
            exit(false);
        for Position := 1 to 8 do
            if not (CopyStr(Flags, Position, 1) in ['0', '1']) then
                exit(false);
        exit(true);
    end;

    // True when the Transaction Type has the flag at this position (1 Free Trade Zone ... 5 Continuous Supply ... 8 Export).
    procedure HasTransactionFlag(TransactionTypeCode: Code[10]; Position: Integer): Boolean
    var
        TransactionType: Record "Transaction Type";
    begin
        if TransactionTypeCode = '' then
            exit(false);
        if not TransactionType.Get(TransactionTypeCode) then
            exit(false);
        exit(CopyStr(GetTransactionFlags(TransactionType), Position, 1) = '1');
    end;

    procedure GetFlagModifier(Position: Integer): Text
    begin
        case Position of
            1:
                exit('free_trade_zone');
            2:
                exit('deemed_supply');
            3:
                exit('margin_scheme');
            4:
                exit('summary');
            5:
                exit('continuous_supply');
            6:
                exit('disclosed_agent');
            7:
                exit('e_commerce');
            8:
                exit('export');
        end;
        exit('');
    end;

    // SHA-256 of the sales header and its lines (normal fields only). Fields that change without changing the
    // e-invoice (Status from Release, No. Printed, the validation fields themselves, system fields) are left out.
    procedure GetDocumentFingerprint(SalesHeader: Record "Sales Header"): Text
    var
        SalesLine: Record "Sales Line";
        CryptographyManagement: Codeunit "Cryptography Management";
        HeaderRef: RecordRef;
        LineRef: RecordRef;
        Content: TextBuilder;
        IgnoredFields: List of [Integer];
        HashAlgorithm: Option MD5,SHA1,SHA256,SHA384,SHA512;
    begin
        IgnoredFields.Add(SalesHeader.FieldNo("I2I E-Invoice Validated"));
        IgnoredFields.Add(SalesHeader.FieldNo("I2I E-Inv. Validation Hash"));
        IgnoredFields.Add(SalesHeader.FieldNo(Status));
        IgnoredFields.Add(SalesHeader.FieldNo("No. Printed"));
        HeaderRef.GetTable(SalesHeader);
        AppendFields(Content, HeaderRef, IgnoredFields);

        Clear(IgnoredFields);
        SalesLine.SetRange("Document Type", SalesHeader."Document Type");
        SalesLine.SetRange("Document No.", SalesHeader."No.");
        if SalesLine.FindSet() then
            repeat
                LineRef.GetTable(SalesLine);
                AppendFields(Content, LineRef, IgnoredFields);
            until SalesLine.Next() = 0;
        exit(CryptographyManagement.GenerateHash(Content.ToText(), HashAlgorithm::SHA256));
    end;

    local procedure AppendFields(var Content: TextBuilder; RecRef: RecordRef; IgnoredFields: List of [Integer])
    var
        FieldRef: FieldRef;
        Index: Integer;
    begin
        for Index := 1 to RecRef.FieldCount() do begin
            FieldRef := RecRef.FieldIndex(Index);
            if (FieldRef.Class() = FieldClass::Normal) and (FieldRef.Number() < 2000000000) and not IgnoredFields.Contains(FieldRef.Number()) then
                if not (FieldRef.Type() in [FieldType::Blob, FieldType::Media, FieldType::MediaSet]) then begin
                    Content.Append(Format(FieldRef.Value(), 0, 9));
                    Content.Append('|');
                end;
        end;
        Content.Append('#');
    end;

    var
        UAEPeppolSchemeTxt: Label '0235', Locked = true;
        NotActiveErr: Label 'E-invoicing is not active. On E-Invoice Setup, turn on Enabled and set the Go-Live Date (or, outside PROD, a Test Start Date).';
        BeforeTestStartErr: Label '%1 %2 was posted on %3, before the testing period starts (Test Start Date %4).', Comment = '%1 = document type, %2 = no., %3 = posting date, %4 = test start date';
        BeforeGoLiveErr: Label '%1 %2 was posted on %3, before the e-invoicing Go-Live Date (%4). Documents posted before go-live are not e-invoiced.', Comment = '%1 = document type, %2 = no., %3 = posting date, %4 = go-live date';
}
