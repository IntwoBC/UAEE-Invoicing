enum 50216 "I2I Credit Note Reason"
{
    // BTAE-03 values accepted by Complyance (extensions.ae_creditNoteReasonCode).
    Extensible = true;

    value(0; " ")
    {
        Caption = ' ';
    }
    value(1; SUPPLY_CANCELLED)
    {
        Caption = 'SUPPLY_CANCELLED - supply cancelled';
    }
    value(2; TAX_TREATMENT_CHANGED)
    {
        Caption = 'TAX_TREATMENT_CHANGED - tax treatment changed';
    }
    value(3; CONSIDERATION_ALTERED)
    {
        Caption = 'CONSIDERATION_ALTERED - price or amount changed';
    }
    value(4; GOODS_OR_SERVICES_RETURNED)
    {
        Caption = 'GOODS_OR_SERVICES_RETURNED - goods or services returned';
    }
    value(5; TAX_APPLIED_IN_ERROR)
    {
        Caption = 'TAX_APPLIED_IN_ERROR - VAT charged in error';
    }
    value(6; VOLUME_DISCOUNT)
    {
        Caption = 'VOLUME_DISCOUNT - volume discount';
    }
}
