tableextension 50218 "I2I Return Shipment Header" extends "Return Shipment Header"
{
    fields
    {
        field(50200; "I2I Buy-from County"; Code[20])
        {
            Caption = 'Buy-from County';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Buy-from Country/Region Code"));
        }
        field(50201; "I2I Pay-to County"; Code[20])
        {
            Caption = 'Pay-to County';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Pay-to Country/Region Code"));
        }
    }
}
