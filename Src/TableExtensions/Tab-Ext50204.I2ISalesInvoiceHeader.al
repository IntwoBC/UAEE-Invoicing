tableextension 50204 "I2I Sales Invoice Header" extends "Sales Invoice Header"
{
    fields
    {
        field(50200; "I2I Remittance Reference"; Text[100])
        {
            Caption = 'Remittance Reference';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(50201; "I2I Invoice Period Start Date"; Date)
        {
            Caption = 'Invoicing Period Start Date';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(50202; "I2I Invoice Period End Date"; Date)
        {
            Caption = 'Invoicing Period End Date';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(50203; "I2I Customs Reference"; Text[50])
        {
            Caption = 'Customs Reference';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(50204; "I2I Billing Frequency"; Code[10])
        {
            Caption = 'Billing Frequency';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "I2I Billing Frequencies"."I2I Code";
        }
        field(50222; "I2I Billing Frequency Note"; Text[250])
        {
            Caption = 'Billing Frequency Note';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(50205; "I2I E-Invoice Status"; Enum "I2I E-Invoice Status")
        {
            Caption = 'ASP Status';
            DataClassification = ToBeClassified;
        }
        field(50206; "I2I Sell-to County"; Code[20])
        {
            Caption = 'Sell-to County';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Sell-to Country/Region Code"));
        }
        field(50207; "I2I Bill-to County"; Code[20])
        {
            Caption = 'Bill-to County';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Bill-to Country/Region Code"));
        }
        field(50208; "I2I Ship-to County"; Code[20])
        {
            Caption = 'Ship-to County';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Ship-to Country/Region Code"));
        }
        field(50209; "I2I FTA Status"; Enum "I2I FTA Status")
        {
            Caption = 'FTA Status';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }
}
