tableextension 50213 "I2I Ship-to Address" extends "Ship-to Address"
{
    fields
    {
        field(50200; "I2I County"; Code[20])
        {
            Caption = 'County';
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Country/Region Code"));

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."County" := Rec."I2I County";
            end;
        }
    }
}
