tableextension 50200 "I2I G/L Account" extends "G/L Account"
{
    fields
    {
        field(50200; "I2I SAC Code"; Code[20])
        {
            Caption = 'SAC Code';
            DataClassification = ToBeClassified;
        }
    }
}
