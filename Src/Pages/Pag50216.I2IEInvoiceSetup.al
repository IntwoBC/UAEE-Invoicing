page 50216 "I2I E-Invoice Setup"
{
    ApplicationArea = All;
    Caption = 'E-Invoice Setup';
    PageType = Card;
    SourceTable = "I2I E-Invoice Setup";
    UsageCategory = Administration;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(Connection)
            {
                Caption = 'Connection';

                field("I2I Enabled"; Rec."I2I Enabled")
                {
                    ToolTip = 'Specifies whether e-invoicing is active. When off, posting checks are skipped and the SEND job does nothing.';
                }
                field("I2I Environment"; Rec."I2I Environment")
                {
                    ToolTip = 'Specifies the environment. PROD sends "environment": "production" to Complyance; STAGE and UAT send "sandbox". The API key must match.';

                    trigger OnValidate()
                    begin
                        SetTestPeriodVisible();
                        CurrPage.Update();
                    end;
                }
                field("I2I Base URL"; Rec."I2I Base URL")
                {
                    ToolTip = 'Specifies the Complyance base URL. Blank = https://prod.gets.complyance.io.';
                }
                field("I2I Submit Path"; Rec."I2I Submit Path")
                {
                    ToolTip = 'Specifies the submit path. Blank = /api/v3/unify.';
                }
                field("I2I Status Path"; Rec."I2I Status Path")
                {
                    ToolTip = 'Specifies the document status path. Blank = /api/v3/documents/. The document ID and ?type=sales are added automatically.';
                }
                field("I2I Extra Headers"; Rec."I2I Extra Headers")
                {
                    ToolTip = 'Specifies extra HTTP headers as name: value pairs separated by semicolons, for example new-api: true. new-api: true is always sent.';
                }
                field(ClientSecret; I2IClientSecretText)
                {
                    ApplicationArea = All;
                    Caption = 'API Key';
                    ExtendedDatatype = Masked;
                    Editable = APIKeyEditable;
                    ToolTip = 'Specifies the Complyance API key for the selected environment. Choose Edit API Key to change it, then Done Editing.';

                    trigger OnValidate()
                    begin
                        if I2IClientSecretText <> '********' then
                            Rec.SetClientSecret(I2IClientSecretText);
                        if Rec.HasClientSecret() then
                            I2IClientSecretText := '********'
                        else
                            I2IClientSecretText := '';
                        APIKeyStored := Rec.HasClientSecret();
                    end;
                }
                field(APIKeyStored; APIKeyStored)
                {
                    ApplicationArea = All;
                    Caption = 'API Key stored';
                    Editable = false;
                    ToolTip = 'Specifies whether an API key is stored for the selected environment.';
                }
                field("I2I Timeout (ms)"; Rec."I2I Timeout (ms)")
                {
                    ToolTip = 'Specifies the HTTP timeout in milliseconds. 0 = 60000.';
                }
                field("I2I API Header"; Rec."I2I API Header")
                {
                    ToolTip = 'Specifies the API header value. Stored for later use.';
                }
            }
            group(RequestValues)
            {
                Caption = 'Request values';

                field("I2I Source Name"; Rec."I2I Source Name")
                {
                    ToolTip = 'Specifies the Source Name registered in Complyance Onboard. Sent as source = name:version.';
                }
                field("I2I Source Version"; Rec."I2I Source Version")
                {
                    ToolTip = 'Specifies the Source Version registered in Complyance Onboard.';
                }
                field("I2I Purpose"; Rec."I2I Purpose")
                {
                    ToolTip = 'Specifies the purpose used by the SEND job. Use validate to test without storing or reporting; use invoicing to send.';
                }
                field("I2I Validation Purpose"; Rec."I2I Validation Purpose")
                {
                    ToolTip = 'Specifies the purpose used when validating with Complyance. Stored for later use.';
                }
                field("I2I ASP"; Rec."I2I ASP")
                {
                    ToolTip = 'Specifies the accredited service provider.';
                }
            }
            group(Processing)
            {
                Caption = 'Processing';

                field("I2I Test Start Date"; Rec."I2I Test Start Date")
                {
                    Visible = TestPeriodVisible;
                    Style = Attention;
                    ToolTip = 'Specifies the start of the testing period: documents posted from this date until the Go-Live Date are e-invoiced too, but only while Environment is not PROD. Clear it to end testing.';
                }
                field("I2I Go-Live Date"; Rec."I2I Go-Live Date")
                {
                    ToolTip = 'Specifies the first posting date that is e-invoiced. Earlier documents are not checked or sent.';
                }
                field("I2I Max Technical Retries"; Rec."I2I Max Technical Retries")
                {
                    ToolTip = 'Specifies how many times a technical failure is retried.';
                }
                field("I2I Default Unit Code"; Rec."I2I Default Unit Code")
                {
                    ToolTip = 'Specifies the UN/ECE unit code (IBT-130) used when a line has no unit of measure, or its unit has no International Standard Code. If it matches a Unit of Measure Code or International Standard Code, that unit is also populated on G/L Account sales lines. Use C62 (one / unit) for fees and services.';
                }
                field("I2I Send Item Type"; Rec."I2I Send Item Type")
                {
                    ToolTip = 'Specifies whether the item type (Goods, Services, ...) is sent on each line. When it is off, the item type is sent empty.';
                }
                field("I2I Nest Payload"; Rec."I2I Nest Payload")
                {
                    ToolTip = 'Specifies whether the document is wrapped in an extra "payload" level when it is sent. Turn it on when the Complyance field mapping paths start with "payload." (mapping built from whole sample files).';
                }
                field("I2I Source"; Rec."I2I Source")
                {
                    Visible = false;
                    ToolTip = 'Fallback only. Source Name and Source Version take precedence.';
                }
                field("I2I Client ID"; Rec."I2I Client ID")
                {
                    Visible = false;
                    ToolTip = 'Not used by Complyance.';
                }
                field("I2I Token Expires At"; Rec."I2I Token Expires At")
                {
                    Visible = false;
                    ToolTip = 'Not used by Complyance.';
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action("I2I Edit API Key")
            {
                ApplicationArea = All;
                Caption = 'Edit API Key';
                ToolTip = 'Unlocks the API Key field so a new key can be entered. Choose Done Editing when finished.';
                Image = EncryptionKeys;
                Visible = not APIKeyEditable;
                Promoted = true;
                PromotedCategory = Process;
                PromotedOnly = true;

                trigger OnAction()
                begin
                    if not Confirm(EditAPIKeyQst, false, Rec."I2I Environment") then
                        exit;
                    APIKeyEditable := true;
                    CurrPage.Update(false);
                end;
            }
            action("I2I Done Editing API Key")
            {
                ApplicationArea = All;
                Caption = 'Done Editing';
                ToolTip = 'Locks the API Key field again.';
                Image = Approve;
                Visible = APIKeyEditable;
                Promoted = true;
                PromotedCategory = Process;
                PromotedOnly = true;

                trigger OnAction()
                begin
                    CurrPage.SaveRecord();
                    APIKeyEditable := false;
                    CurrPage.Update(false);
                    if Rec.HasClientSecret() then
                        Message(APIKeyLockedMsg)
                    else
                        Message(NoAPIKeyMsg);
                end;
            }
            action("I2I Test Connection")
            {
                ApplicationArea = All;
                Caption = 'Test Connection';
                ToolTip = 'Checks that Business Central can reach Complyance and that the API key is accepted. Sends one read-only request; nothing is created or changed.';
                Image = ValidateEmailLoggingSetup;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;
                PromotedOnly = true;

                trigger OnAction()
                var
                    APIClient: Codeunit "I2I E-Invoice API Client";
                    ResultText: Text;
                begin
                    CurrPage.SaveRecord();
                    if APIClient.TestConnection(ResultText) then
                        Message(ResultText)
                    else
                        Message(ConnectionFailedMsg, ResultText);
                end;
            }
            action("I2I Create Job Queue Entries")
            {
                ApplicationArea = All;
                Caption = 'Create Job Queue Entries';
                ToolTip = 'Creates the recurring jobs: SEND submits Open documents to Complyance, REPORT checks the status of accepted documents.';
                Image = Setup;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;
                PromotedOnly = true;

                trigger OnAction()
                var
                    JobQueueCreator: Codeunit "I2I E-Invoice Job Queue Create";
                begin
                    JobQueueCreator.CreateJobQueueEntries();
                    Message('E-Invoice Job Queue entries have been created or already exist.');
                end;
            }
        }
    }
    // A setup table has exactly one record. Create it the first time the page opens,
    // otherwise the card is empty and every field is read-only.
    // Field visibility is only applied when the page opens, so set it here.
    trigger OnOpenPage()
    begin
        Rec.Reset();
        if not Rec.Get() then begin
            Rec.Init();
            Rec.Insert(true);
        end;
        SetTestPeriodVisible();
    end;

    trigger OnAfterGetRecord()
    begin
        SetTestPeriodVisible();
        APIKeyStored := Rec.HasClientSecret();
        if Rec.HasClientSecret() then
            I2IClientSecretText := '********'
        else
            I2IClientSecretText := '';
    end;

    // A testing period is only possible outside PROD (STAGE / UAT), so the field is hidden in PROD.
    local procedure SetTestPeriodVisible()
    begin
        TestPeriodVisible := Rec."I2I Environment" <> Rec."I2I Environment"::PROD;
    end;

    var
        I2IClientSecretText: Text;
        APIKeyStored: Boolean;
        // The API key can only be changed after Edit API Key; it is locked again by Done Editing or when the page closes.
        APIKeyEditable: Boolean;
        TestPeriodVisible: Boolean;
        EditAPIKeyQst: Label 'You are about to change the Complyance API key for environment %1.\A wrong key stops all e-invoices from being sent.\Do you want to continue?', Comment = '%1 = environment';
        APIKeyLockedMsg: Label 'The API key is saved and locked. Use Test Connection to check it.';
        NoAPIKeyMsg: Label 'No API key is stored. E-invoices cannot be sent until a key is entered.';
        ConnectionFailedMsg: Label 'Connection failed.\\%1', Comment = '%1 = reason and how to fix it';
}
