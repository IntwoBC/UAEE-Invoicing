tableextension 50201 "I2I Customer" extends Customer
{
    fields
    {
        field(50200; "I2I Peppol ID"; Text[50])
        {
            Caption = 'Peppol ID';
            DataClassification = ToBeClassified;
        }
        field(50201; "I2I Registration Type"; Code[20])
        {
            Caption = 'Registration Type';
            TableRelation = "I2I E-Inv Registration Type"."I2I Code";
        }
        field(50202; "I2I Trade Lic. Iss. Authority"; Text[100])
        {
            Caption = 'Trade Licence Issuing Authority';
            DataClassification = ToBeClassified;
        }
        field(50203; "I2I Free Zone Entity"; Boolean)
        {
            Caption = 'Free Zone Entity';
            DataClassification = ToBeClassified;
        }
        field(50204; "I2I County"; Code[20])
        {
            Caption = 'County';
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Country/Region Code"));

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."County" := Rec."I2I County";
            end;
        }
        field(50205; "I2I Peppol ID available"; Boolean)
        {
            Caption = 'Peppol ID available';
            DataClassification = ToBeClassified;
        }
    }
}
