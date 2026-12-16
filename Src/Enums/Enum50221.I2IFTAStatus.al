enum 50221 "I2I FTA Status"
{
    // Result of the tax authority (FTA) for the e-invoice, read from the Complyance status response.
    Extensible = true;

    value(0; " ") { Caption = ' '; }
    // Sent to the FTA (C5), no answer yet.
    value(1; Submitted) { Caption = 'Submitted'; }
    // Response code AB: received by the FTA.
    value(2; Acknowledged) { Caption = 'Acknowledged'; }
    // Response code AP, or FTA approval APPROVED.
    value(3; Accepted) { Caption = 'Accepted'; }
    // Response code RE, or FTA approval REJECTED.
    value(4; Rejected) { Caption = 'Rejected'; }
}
