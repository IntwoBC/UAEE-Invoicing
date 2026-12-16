pageextension 50238 "I2I Business Manager RC" extends "Business Manager Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(I2IEInvoiceActivities; "I2I E-Invoice Activities")
            {
                ApplicationArea = All;
            }
            // part(I2IEInvoiceStatusChart; "I2I E-Invoice Status Chart")
            // {
            //     ApplicationArea = All;
            // }
        }
    }
    actions
    {
        addafter(Action41)
        {
            group(I2IEInvoice)
            {
                Caption = 'E-Invoice';
                Image = Home;

                action(I2IEInvoiceList)
                {
                    ApplicationArea = All;
                    Caption = 'E-Invoices';
                    Image = ElectronicDoc;
                    RunObject = Page "I2I E-Invoice List";
                    ToolTip = 'View the e-invoices sent to Complyance and their status.';
                }
                action(I2IEInvoiceLogEntries)
                {
                    ApplicationArea = All;
                    Caption = 'Log Entries';
                    Image = Log;
                    RunObject = Page "I2I E-Invoice Log Entires";
                    ToolTip = 'View E-Invoice submission and processing log entries.';
                }
                action(I2IEInvoiceSetup)
                {
                    ApplicationArea = All;
                    Caption = 'E-Invoice Setup';
                    Image = Setup;
                    RunObject = Page "I2I E-Invoice Setup";
                    ToolTip = 'Configure E-Invoice processing and submission settings.';
                }
            }
        }
    }
}
