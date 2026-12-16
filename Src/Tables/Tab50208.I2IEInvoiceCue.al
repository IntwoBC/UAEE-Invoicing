table 50208 "I2I E-Invoice Cue"
{
    // Role center cues: number of posted sales invoices and credit memos per E-Invoice Status.
    // One record (empty key); every count is a FlowField, so nothing is stored.
    Caption = 'E-Invoice Cue';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
        }
        field(2; "Invoices Pending"; Integer)
        {
            Caption = 'Invoices Open';
            FieldClass = FlowField;
            CalcFormula = count("Sales Invoice Header" where("I2I E-Invoice Status" = const(Open)));
            Editable = false;
        }
        field(3; "Invoices In Progress"; Integer)
        {
            Caption = 'Invoices In Progress';
            FieldClass = FlowField;
            CalcFormula = count("Sales Invoice Header" where("I2I E-Invoice Status" = const("In Progress")));
            Editable = false;
        }
        field(4; "Invoices Processed"; Integer)
        {
            Caption = 'Invoices Accepted';
            FieldClass = FlowField;
            CalcFormula = count("Sales Invoice Header" where("I2I E-Invoice Status" = const(Processed)));
            Editable = false;
        }
        field(5; "Invoices Failed"; Integer)
        {
            Caption = 'Invoices Failed';
            FieldClass = FlowField;
            CalcFormula = count("Sales Invoice Header" where("I2I E-Invoice Status" = const(Failed)));
            Editable = false;
        }
        field(6; "Invoices Error"; Integer)
        {
            Caption = 'Invoices Technical Error';
            FieldClass = FlowField;
            CalcFormula = count("Sales Invoice Header" where("I2I E-Invoice Status" = const(Error)));
            Editable = false;
        }
        field(7; "Cr. Memos Pending"; Integer)
        {
            Caption = 'Credit Memos Open';
            FieldClass = FlowField;
            CalcFormula = count("Sales Cr.Memo Header" where("I2I E-Invoice Status" = const(Open)));
            Editable = false;
        }
        field(8; "Cr. Memos In Progress"; Integer)
        {
            Caption = 'Credit Memos In Progress';
            FieldClass = FlowField;
            CalcFormula = count("Sales Cr.Memo Header" where("I2I E-Invoice Status" = const("In Progress")));
            Editable = false;
        }
        field(9; "Cr. Memos Processed"; Integer)
        {
            Caption = 'Credit Memos Accepted';
            FieldClass = FlowField;
            CalcFormula = count("Sales Cr.Memo Header" where("I2I E-Invoice Status" = const(Processed)));
            Editable = false;
        }
        field(10; "Cr. Memos Failed"; Integer)
        {
            Caption = 'Credit Memos Failed';
            FieldClass = FlowField;
            CalcFormula = count("Sales Cr.Memo Header" where("I2I E-Invoice Status" = const(Failed)));
            Editable = false;
        }
        field(11; "Cr. Memos Error"; Integer)
        {
            Caption = 'Credit Memos Technical Error';
            FieldClass = FlowField;
            CalcFormula = count("Sales Cr.Memo Header" where("I2I E-Invoice Status" = const(Error)));
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }
}
