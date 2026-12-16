pageextension 50209 "I2I Countries/Regions" extends "Countries/Regions"
{
    actions
    {
        addlast(Processing)
        {
            action(Counties)
            {
                Caption = 'Counties';
                ApplicationArea = All;
                Image = ListPage;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;
                ToolTip = 'View and manage counties for the selected country or region.';
                RunObject = Page "I2I Counties";
                RunPageLink = "I2I Country Region Code" = field(Code);
                RunPageMode = Edit;
            }
        }
    }
}
