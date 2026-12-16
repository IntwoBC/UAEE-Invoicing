pageextension 50237 "I2I Change Exchange Rate" extends "Change Exchange Rate"
{
    layout
    {
        modify(CurrentExchRate)
        {
            Editable = not IsFixedRate;
        }
        modify(RefExchRate)
        {
            Editable = not IsFixedRate;
        }
        modify(CurrentExchRate2)
        {
            Editable = not IsFixedRate;
        }
        modify(RefExchRate2)
        {
            Editable = not IsFixedRate;
        }
    }

    var
        Currency: Record Currency;
        IsFixedRate: Boolean;

    trigger OnOpenPage()
    begin
        IsFixedRate := false;
        if Currency.Get(CurrencyCode) then
            IsFixedRate := Currency."I2I Fixed Rate";
    end;
}
