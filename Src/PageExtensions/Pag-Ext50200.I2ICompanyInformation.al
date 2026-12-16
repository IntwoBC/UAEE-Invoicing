pageextension 50200 "I2I Company Information" extends "Company Information"
{
    layout
    {
        modify(County)
        {
            Visible = false;
        }
        addlast(content)
        {
            group("E-Invoicing")
            {
                Caption = 'E-Invoicing';
                field("I2I Peppol ID"; Rec."I2I Peppol ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Peppol ID field.', Comment = '%';
                }
                field("I2I Registration Type"; Rec."I2I Registration Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Registration Type field.', Comment = '%';
                }
                field("I2I Trade Lic. Iss. Authority"; Rec."I2I Trade Lic. Iss. Authority")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Trade Lic. Iss. Authority field.', Comment = '%';
                }
                field("I2I Tax Scheme"; Rec."I2I Tax Scheme")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Tax Scheme field.', Comment = '%';
                }
                field("I2I Business Process Type"; Rec."I2I Business Process Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Business Process Type field.', Comment = '%';
                }
                field("I2I Specification Identifier"; Rec."I2I Specification Identifier")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Specification Identifier field.', Comment = '%';
                }
                field("I2I SAC Scheme"; Rec."I2I SAC Scheme")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the SAC Scheme field.', Comment = '%';
                }
                field("I2I County"; Rec."I2I County")
                {
                    ApplicationArea = All;
                    CaptionClass = '3,' + CountyCaption;
                    ToolTip = 'Specifies the county, state, or emirate of the company.', Comment = '%';
                }
                field("I2I Tax Currency"; Rec."I2I Tax Currency")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the I2I Tax Currency field.', Comment = '%';
                }
                field("I2I Domestic Peppol ID"; Rec."I2I Domestic Peppol ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Domestic Peppol ID field.', Comment = '%';
                }
                field("I2I Exports Peppol ID"; Rec."I2I Exports Peppol ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Exports Peppol ID field.', Comment = '%';
                }
                field("I2I Deemed Supplies Peppol ID"; Rec."I2I Deemed Supplies Peppol ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the value of the Deemed Supplies Peppol ID field.', Comment = '%';
                }
            }
        }
    }
    var
        CountyCaption: Text;

    trigger OnAfterGetRecord()
    var
        CountryRegion: Record "Country/Region";
    begin
        CountyCaption := 'County';
        if CountryRegion.Get(Rec."Country/Region Code") then
            if CountryRegion."County Name" <> '' then
                CountyCaption := CountryRegion."County Name";
    end;
}
