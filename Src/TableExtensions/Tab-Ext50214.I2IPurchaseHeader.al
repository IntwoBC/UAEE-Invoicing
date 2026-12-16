tableextension 50214 "I2I Purchase Header" extends "Purchase Header"
{
    fields
    {
        field(50200; "I2I Buy-from County"; Code[20])
        {
            Caption = 'Buy-from County';
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Buy-from Country/Region Code"));

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."Buy-from County" := Rec."I2I Buy-from County";
            end;
        }
        field(50201; "I2I Pay-to County"; Code[20])
        {
            Caption = 'Pay-to County';
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Pay-to Country/Region Code"));

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."Pay-to County" := Rec."I2I Pay-to County";
            end;
        }
    }
}
