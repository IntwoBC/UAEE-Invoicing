pageextension 50236 "I2I Currency Exchange Rates" extends "Currency Exchange Rates"
{
    layout
    {
        modify("Exchange Rate Amount")
        {
            Editable = not IsFixedRate;
        }
        modify("Relational Exch. Rate Amount")
        {
            Editable = not IsFixedRate;
        }
        modify("Adjustment Exch. Rate Amount")
        {
            Editable = not IsFixedRate;
        }
        modify("Relational Adjmt Exch Rate Amt")
        {
            Editable = not IsFixedRate;
        }
    }

    var
        Currency: Record Currency;
        IsFixedRate: Boolean;

    trigger OnAfterGetRecord()
    begin
        IsFixedRate := false;
        if Currency.Get(Rec."Currency Code") then
            IsFixedRate := Currency."I2I Fixed Rate";
    end;
}
