table 50202 "I2I Counties"
{
    Caption = 'Counties';
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "I2I Country Region Code"; Code[20])
        {
            Caption = 'Country Region Code';
        }
        field(2; "I2I County Code"; Code[20])
        {
            Caption = 'County Code';
        }
        field(3; "I2I County Name"; Text[100])
        {
            Caption = 'County Name';
        }
    }
    keys
    {
        key(PK; "I2I Country Region Code", "I2I County Code")
        {
            Clustered = true;
        }
    }
    fieldgroups
    {
        fieldgroup(DropDown; "I2I Country Region Code", "I2I County Code", "I2I County Name") { }
    }
}
