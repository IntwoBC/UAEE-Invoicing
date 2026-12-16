table 50200 "I2I E-Inv Registration Type"
{
    Caption = 'E-Inv Registration Type';
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "I2I Code"; Code[20])
        {
            Caption = 'Code';
        }
        field(2; "I2I Description"; Text[50])
        {
            Caption = 'Description';
        }
    }
    keys
    {
        key(PK; "I2I Code")
        {
            Clustered = true;
        }
    }
    fieldgroups
    {
        fieldgroup(DropDown; "I2I Code", "I2I Description") { }
    }
}
