enum 50212 "I2I PINT Payment Means"
{
    Extensible = true;

    value(0; " ")
    {
        Caption = ' ';
    }
    value(1; "10")
    {
        Caption = 'IN_CASH';
    }
    value(2; "20")
    {
        Caption = 'CHEQUE';
    }
    value(3; "30")
    {
        Caption = 'CREDIT_TRANSFER';
    }
    value(4; "49")
    {
        Caption = 'DIRECT_DEBIT';
    }
    value(5; "54")
    {
        Caption = 'CREDIT_CARD';
    }
    value(6; "55")
    {
        Caption = 'DEBIT_CARD';
    }
    value(7; "68")
    {
        Caption = 'ONLINE_PAYMENT_SERVICE';
    }
    value(8; "1")
    {
        Caption = 'INSTRUMENT_NOT_DEFINED';
    }
    value(9; "21")
    {
        Caption = 'BANKERS_DRAFT';
    }
}
