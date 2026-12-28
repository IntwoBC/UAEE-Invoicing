permissionset 50201 "I2I E-INV USER"
{
    // Everyday users: post sales documents, revalidate, send and check status.
    // Setup and lookups are read-only. E-Invoice log tables are read directly and written
    // only indirectly (lowercase imd), i.e. through the extension's codeunits, which carry
    // their own Permissions property. Users cannot edit the log by hand.
    Caption = 'UAE E-Invoicing - User';
    Assignable = true;
    Access = Public;

    Permissions = tabledata "I2I E-Inv Registration Type" = R,
                  tabledata "I2I Billing Frequencies" = R,
                  tabledata "I2I Counties" = R,
                  tabledata "I2I E-Invoice Setup" = R,
                  tabledata "I2I E-Invoice Log Entry" = Rimd,
                  tabledata "I2I E-Invoice Header" = Rimd,
                  tabledata "I2I E-Invoice Line" = Rimd,
                  tabledata "I2I E-Invoice Error" = Rimd,
                  tabledata "I2I E-Invoice Cue" = RIMD,
                  table "I2I E-Inv Registration Type" = X,
                  table "I2I Billing Frequencies" = X,
                  table "I2I Counties" = X,
                  table "I2I E-Invoice Setup" = X,
                  table "I2I E-Invoice Log Entry" = X,
                  table "I2I E-Invoice Header" = X,
                  table "I2I E-Invoice Line" = X,
                  table "I2I E-Invoice Error" = X,
                  table "I2I E-Invoice Cue" = X,
                  codeunit "I2I E-Inv. JSON Builder" = X,
                  codeunit "I2I E-Inv. JSON Export" = X,
                  codeunit "I2I E-Invoice Sender" = X,
                  codeunit "I2I E-Invoice Validator" = X,
                  codeunit "I2I E-Invoice Log Mgt." = X,
                  codeunit "I2I E-Invoice Doc. Processor" = X,
                  codeunit "I2I E-Invoice Report Job" = X,
                  codeunit "I2I E-Invoice Job Queue Runner" = X,
                  codeunit "I2I E-Invoice Job Queue Create" = X,
                  codeunit "I2I E-Invoice API Client" = X,
                  codeunit "I2I E-Invoice Post Validator" = X,
                  codeunit "E-Invoice Events" = X,
                  codeunit "I2I E-Inv. Data Helper" = X,
                  codeunit "I2I E-Invoice Header Mgt." = X,
                  codeunit "I2I E-Inv. Error Display" = X,
                  codeunit "I2I County Caption Service" = X,
                  codeunit "I2I Aditum Events" = X,
                  page "I2I E-Inv Registration Types" = X,
                  page "I2I Billing Frequencies" = X,
                  page "I2I Counties" = X,
                  page "I2I E-Invoice Setup" = X,
                  page "I2I E-Invoice Log Entires" = X,
                  page "I2I E-Invoice Payload Viewer" = X,
                  page "I2I E-Invoice List" = X,
                  page "I2I E-Invoice Document" = X,
                  page "I2I E-Invoice Lines" = X,
                  page "I2I E-Invoice Errors" = X,
                  page "I2I E-Invoice Activity" = X,
                  page "I2I E-Invoice Log Details" = X,
                  page "I2I E-Invoice Activities" = X,
                  page "I2I E-Invoice Status Chart" = X,
                  page "I2I Reason Code" = X;
}
