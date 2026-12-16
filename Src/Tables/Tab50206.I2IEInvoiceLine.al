table 50206 "I2I E-Invoice Line"
{
    // One record per lineItems[] entry of the e-invoice.
    Caption = 'E-Invoice Line';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            TableRelation = "I2I E-Invoice Header";
        }
        field(2; "Line No."; Integer)
        {
            Caption = 'Line No.';
        }
        field(3; "Document Type"; Enum "Sales Document Type")
        {
            Caption = 'Document Type';
        }
        field(4; "Document No."; Code[20])
        {
            Caption = 'Document No.';
        }
        field(5; "Source Line No."; Integer)
        {
            Caption = 'Source Line No.';
        }
        field(6; "Type"; Enum "Sales Line Type")
        {
            Caption = 'Type';
        }
        field(7; "No."; Code[20])
        {
            Caption = 'No.';
        }
        field(10; "Line ID"; Text[10])
        {
            Caption = 'Line ID (IBT-126)';
        }
        field(11; "Name"; Text[100])
        {
            Caption = 'Item Name (IBT-153)';
        }
        field(12; "Description"; Text[250])
        {
            Caption = 'Description (IBT-154)';
        }
        field(13; "Quantity"; Decimal)
        {
            Caption = 'Quantity (IBT-129)';
            DecimalPlaces = 0 : 5;
        }
        field(14; "Unit Code"; Text[10])
        {
            Caption = 'Unit Code (IBT-130)';
        }
        field(15; "Net Price"; Decimal)
        {
            Caption = 'Net Price (IBT-146)';
            DecimalPlaces = 2 : 5;
        }
        field(16; "Gross Price"; Decimal)
        {
            Caption = 'Gross Price (IBT-148)';
            DecimalPlaces = 2 : 5;
        }
        field(17; "Base Quantity"; Decimal)
        {
            Caption = 'Base Quantity (IBT-149)';
            DecimalPlaces = 0 : 5;
        }
        field(18; "Taxable Amount"; Decimal)
        {
            Caption = 'Taxable Amount (IBT-131)';
            AutoFormatType = 1;
        }
        field(19; "Tax Category"; Code[10])
        {
            Caption = 'Tax Category (IBT-151)';
        }
        field(20; "Tax Rate"; Decimal)
        {
            Caption = 'Tax Rate % (IBT-152)';
            DecimalPlaces = 0 : 2;
        }
        field(21; "VAT Amount"; Decimal)
        {
            Caption = 'VAT Amount';
            AutoFormatType = 1;
        }
        field(22; "Line Total"; Decimal)
        {
            Caption = 'Line Total incl. VAT';
            AutoFormatType = 1;
        }
        field(23; "Exemption Reason"; Text[250])
        {
            Caption = 'Exemption Reason (IBT-185)';
        }
        field(24; "Exemption Reason Code"; Text[50])
        {
            Caption = 'Exemption Reason Code (IBT-186)';
        }
        field(25; "Item Type"; Text[20])
        {
            Caption = 'Item Type (BTAE-13)';
        }
        field(26; "SAC Code"; Text[20])
        {
            Caption = 'SAC Code (BTAE-17)';
        }
        field(27; "HS Code"; Text[20])
        {
            Caption = 'HS Code (IBT-158)';
        }
        field(28; "Line Amount (AED)"; Decimal)
        {
            Caption = 'Line Amount in AED (BTAE-10)';
            AutoFormatType = 1;
        }
        field(29; "VAT Amount (AED)"; Decimal)
        {
            Caption = 'VAT Amount in AED (BTAE-08)';
            AutoFormatType = 1;
        }
        field(40; "Status"; Enum "I2I E-Inv. Line Status")
        {
            Caption = 'Status';
        }
        field(41; "Error Message"; Text[2048])
        {
            Caption = 'Error Message';
        }
        field(42; "No. of Errors"; Integer)
        {
            Caption = 'No. of Errors';
            FieldClass = FlowField;
            CalcFormula = count("I2I E-Invoice Error" where("Entry No." = field("Entry No."), "Line No." = field("Line No."), Severity = const(Error)));
            Editable = false;
        }
    }
    keys
    {
        key(PK; "Entry No.", "Line No.")
        {
            Clustered = true;
        }
        key(Source; "Entry No.", "Source Line No.")
        {
        }
    }
}
