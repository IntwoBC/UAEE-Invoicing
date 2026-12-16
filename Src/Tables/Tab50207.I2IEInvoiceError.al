table 50207 "I2I E-Invoice Error"
{
    // One record per error: BC checks (Revalidate / SEND) and Complyance (422 or final status).
    Caption = 'E-Invoice Error';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            TableRelation = "I2I E-Invoice Header";
        }
        field(2; "Error No."; Integer)
        {
            Caption = 'Error No.';
        }
        field(3; "Line No."; Integer)
        {
            Caption = 'Line No. (0 = header)';
        }
        field(4; "Document Type"; Enum "Sales Document Type")
        {
            Caption = 'Document Type';
        }
        field(5; "Document No."; Code[20])
        {
            Caption = 'Document No.';
        }
        field(6; "Source"; Enum "I2I E-Inv. Error Source")
        {
            Caption = 'Source';
        }
        field(7; "GETS Path"; Text[250])
        {
            Caption = 'GETS Path';
        }
        field(8; "Error Code"; Text[100])
        {
            Caption = 'Error Code';
        }
        field(9; "Message"; Text[2048])
        {
            Caption = 'Message';
        }
        field(10; "Attempt No."; Integer)
        {
            Caption = 'Attempt No.';
        }
        field(11; "Created At"; DateTime)
        {
            Caption = 'Created At';
        }
        field(12; Severity; Option)
        {
            Caption = 'Severity';
            OptionMembers = Error,Warning;
            OptionCaption = 'Error,Warning';
        }
    }
    keys
    {
        key(PK; "Entry No.", "Error No.")
        {
            Clustered = true;
        }
        key(Line; "Entry No.", "Line No.")
        {
        }
    }
}
