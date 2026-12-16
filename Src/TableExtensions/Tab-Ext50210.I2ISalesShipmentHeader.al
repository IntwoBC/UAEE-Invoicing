tableextension 50210 "I2I Sales Shipment Header" extends "Sales Shipment Header"
{
    fields
    {
        field(50204; "I2I Billing Frequency"; Code[10])
        {
            Caption = 'Billing Frequency';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "I2I Billing Frequencies"."I2I Code";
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
    }
}
