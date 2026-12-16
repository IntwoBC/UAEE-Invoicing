enum 50217 "I2I VAT Exemption Reason"
{
    // UAE exemption reason codes accepted by Complyance (lineItems[].taxExemptionReasonCode).
    Extensible = true;

    value(0; " ")
    {
        Caption = ' ';
    }
    value(1; CERTAIN_FINANCIAL_SERVICES)
    {
        Caption = 'CERTAIN_FINANCIAL_SERVICES';
    }
    value(2; RESIDENTIAL_UNITS)
    {
        Caption = 'RESIDENTIAL_UNITS';
    }
    value(3; BARE_LAND)
    {
        Caption = 'BARE_LAND';
    }
    value(4; LOCAL_PASSENGER_TRANSPORT)
    {
        Caption = 'LOCAL_PASSENGER_TRANSPORT';
    }
}
