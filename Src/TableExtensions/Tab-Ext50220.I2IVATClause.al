tableextension 50220 "I2I VAT Clause" extends "VAT Clause"
{
    // VAT Clause Code is Code[20], too short for CERTAIN_FINANCIAL_SERVICES, so the
    // Complyance exemption reason code is chosen here. Description = reason text (IBT-120/185).
    fields
    {
        field(50200; "I2I Exemption Reason Code"; Enum "I2I VAT Exemption Reason")
        {
            Caption = 'Exemption Reason Code (PINT AE)';
            DataClassification = CustomerContent;
        }
    }
}
