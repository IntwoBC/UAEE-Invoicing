enum 50213 "I2I E-Invoice Status"
{
    // One status, shared by the posted document and its E-Invoice header.
    Extensible = true;

    value(0; " ") { Caption = ' '; }
    value(1; Open) { Caption = 'Open'; }
    value(2; "In Progress") { Caption = 'In Progress'; }
    // Complyance final_valid: accepted by the tax authority (FTA).
    value(3; Processed) { Caption = 'Accepted'; }
    value(4; Failed) { Caption = 'Failed'; }
    value(5; Error) { Caption = 'Technical Error'; }
    value(6; Validated) { Caption = 'Validated (test only)'; }
    value(7; "Validation Error") { Caption = 'Validation Error'; }
    value(8; Rejected) { Caption = 'Rejected'; }
}
