table 50203 "I2I E-Invoice Setup"
{
    Caption = 'E-Invoice Setup';
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "I2I Primary Key"; Code[20])
        {
            Caption = 'Primary Key';
            DataClassification = ToBeClassified;
        }
        field(2; "I2I Environment"; Enum "I2I E-Invoice Environment")
        {
            Caption = 'Environment';

            trigger OnValidate()
            begin
                if ("I2I Environment" = "I2I Environment"::PROD) and ("I2I Test Start Date" <> 0D) then
                    Error(TestPeriodInProdErr);
            end;
        }
        field(3; "I2I Base URL"; Text[250])
        {
            Caption = 'Base URL';
        }
        field(4; "I2I Client ID"; Text[100])
        {
            Caption = 'Client ID';
        }
        // field(5; "I2I Client Secret"; Text[250])
        // {
        //     Caption = 'I2I Client Secret';
        // }
        field(5; "I2I Token Expires At"; DateTime)
        {
            Caption = 'Token Expires At';
        }
        field(6; "I2I Max Technical Retries"; Integer)
        {
            InitValue = 3;
            Caption = 'Max Technical Retries';
        }
        field(7; "I2I Go-Live Date"; Date)
        {
            Caption = 'Go-Live Date';
            ToolTip = 'Specifies the first posting date that is e-invoiced. Documents posted before it are never validated or sent. While it is blank, e-invoicing is not active.';

            trigger OnValidate()
            begin
                TestTestingPeriod();
                TestGoLiveDate();
            end;
        }
        field(9; "I2I Purpose"; Option)
        {
            Caption = 'Purpose';
            OptionMembers = invoicing,validate;
            OptionCaption = 'invoicing (send and report),validate (test only - nothing is stored)';
        }
        field(10; "I2I Source"; Text[50])
        {
            Caption = 'Source (name:version)';
            Description = 'Fallback only - Source Name and Source Version take precedence.';
        }
        // ---------- Connection ----------
        field(11; "I2I Enabled"; Boolean)
        {
            Caption = 'Enabled';

            trigger OnValidate()
            begin
                TestGoLiveDate();
            end;
        }
        field(12; "I2I Submit Path"; Text[250])
        {
            Caption = 'Submit Path';
        }
        field(13; "I2I Status Path"; Text[250])
        {
            Caption = 'Status Path';
        }
        field(14; "I2I Extra Headers"; Text[250])
        {
            Caption = 'Extra Headers';
        }
        field(15; "I2I Timeout (ms)"; Integer)
        {
            Caption = 'Timeout (ms)';
            InitValue = 60000;
            MinValue = 0;
        }
        field(16; "I2I API Header"; Text[100])
        {
            Caption = 'API Header';
        }
        // ---------- Request values ----------
        field(20; "I2I Source Name"; Text[50])
        {
            Caption = 'Source Name';
        }
        field(21; "I2I Source Version"; Text[20])
        {
            Caption = 'Source Version';
        }
        field(22; "I2I Validation Purpose"; Option)
        {
            Caption = 'Validation Purpose';
            OptionMembers = validate,invoicing;
            OptionCaption = 'validate,invoicing';
        }
        field(26; "I2I ASP"; Enum "I2I E-Invoice ASP")
        {
            Caption = 'ASP';
        }
        field(28; "I2I Default Unit Code"; Code[10])
        {
            Caption = 'Default Unit Code (UN/ECE)';
            TableRelation = "Unit of Measure".Code;
            ToolTip = 'Specifies the UN/ECE Recommendation 20 unit code (IBT-130) sent for lines whose unit of measure has no International Standard Code, or that have no unit of measure (for example G/L Account lines). If it matches a Unit of Measure Code or International Standard Code, that unit is also populated on G/L Account sales lines. C62 = one / unit.';
        }
        field(31; "I2I Test Start Date"; Date)
        {
            Caption = 'Test Start Date';
            ToolTip = 'Specifies the start of the testing period. Documents posted from this date up to the day before the Go-Live Date are e-invoiced too (posting check, send job, Send Now), but only while Environment is not PROD. Clear it to end the testing period.';

            trigger OnValidate()
            begin
                if ("I2I Test Start Date" <> 0D) and ("I2I Environment" = "I2I Environment"::PROD) then
                    Error(TestPeriodInProdErr);
                TestTestingPeriod();
                TestGoLiveDate();
            end;
        }
        field(29; "I2I Nest Payload"; Boolean)
        {
            Caption = 'Nest Payload (mapping uses payload. prefix)';
            ToolTip = 'Specifies whether the document is sent as "payload": { "payload": { ... } }. Turn it on when the field mapping in the Complyance portal was built from whole sample files, so every mapped path starts with "payload.". Turn it off when the mapping paths start directly with header., parties., lineItems. and so on.';
        }
        field(32; "I2I Send Item Type"; Boolean)
        {
            Caption = 'Send Item Type';
            ToolTip = 'Specifies whether the item type (Goods, Services, ...) is sent on each line as lineItems[].extensions.ae_itemType. When it is off, ae_itemType is sent empty.';
        }
    }
    keys
    {
        key(PK; "I2I Primary Key")
        {
            Clustered = true;
        }
    }
    procedure SetClientSecret(NewSecret: Text)
    begin
        if NewSecret = '' then begin
            if IsolatedStorage.Contains(SecretKey(), DataScope::Company) then
                IsolatedStorage.Delete(SecretKey(), DataScope::Company);
            exit;
        end;
        IsolatedStorage.Set(SecretKey(), NewSecret, DataScope::Company);
    end;

    procedure HasClientSecret(): Boolean
    begin
        exit(IsolatedStorage.Contains(SecretKey(), DataScope::Company));
    end;

    // First posting date that is e-invoiced: the Test Start Date while a testing period is set (never in PROD),
    // otherwise the Go-Live Date. 0D = nothing is in scope.
    procedure GetScopeStartDate(): Date
    begin
        if IsTestingPeriodActive() then
            exit("I2I Test Start Date");
        exit("I2I Go-Live Date");
    end;

    // A testing period counts only outside PROD, so it can never open production to older documents.
    procedure IsTestingPeriodActive(): Boolean
    begin
        exit(("I2I Test Start Date" <> 0D) and ("I2I Environment" <> "I2I Environment"::PROD));
    end;

    local procedure TestGoLiveDate()
    begin
        if "I2I Enabled" and (GetScopeStartDate() = 0D) then
            Error(GoLiveRequiredErr);
    end;

    local procedure TestTestingPeriod()
    begin
        if ("I2I Test Start Date" <> 0D) and ("I2I Go-Live Date" <> 0D) and ("I2I Test Start Date" >= "I2I Go-Live Date") then
            Error(TestStartAfterGoLiveErr, "I2I Test Start Date", "I2I Go-Live Date");
    end;

    procedure GetClientSecret(): Text
    var
        Value: Text;
    begin
        if not IsolatedStorage.Get(SecretKey(), DataScope::Company, Value) then
            Error(MissingSecretErr);
        exit(Value);
    end;

    local procedure SecretKey(): Text
    begin
        exit('I2IEInvClientSecret-' + Format("I2I Environment"));
    end;

    var
        GoLiveRequiredErr: Label 'Set the Go-Live Date (or, outside PROD, a Test Start Date) before you enable e-invoicing. Only documents posted on or after that date are e-invoiced.';
        TestPeriodInProdErr: Label 'A testing period cannot be used when Environment is PROD. Clear the Test Start Date first; in production only the Go-Live Date applies.';
        TestStartAfterGoLiveErr: Label 'The Test Start Date (%1) must be before the Go-Live Date (%2).', Comment = '%1 = test start date, %2 = go-live date';
        MissingSecretErr: Label 'The Complyance API key is not set up for this environment (E-Invoice Setup > API Key).';
}
