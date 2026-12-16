table 50201 "I2I Billing Frequencies"
{
    Caption = 'Billing Frequencies';
    DataClassification = ToBeClassified;
    LookupPageId = "I2I Billing Frequencies";

    fields
    {
        field(1; "I2I Code"; Code[10])
        {
            Caption = 'Code';
        }
        field(2; "I2I Description"; Text[100])
        {
            Caption = 'Name';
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
