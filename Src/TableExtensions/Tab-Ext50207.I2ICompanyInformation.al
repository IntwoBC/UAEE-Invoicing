tableextension 50207 "I2I Company Information" extends "Company Information"
{
    fields
    {
        field(50200; "I2I Peppol ID"; Text[50])
        {
            Caption = 'Peppol ID';
            DataClassification = ToBeClassified;
        }
        field(50201; "I2I Registration Type"; Code[20])
        {
            Caption = 'Registration Type';
            TableRelation = "I2I E-Inv Registration Type"."I2I Code";
        }
        field(50202; "I2I Trade Lic. Iss. Authority"; Text[100])
        {
            Caption = 'Trade Lic. Iss. Authority';
            DataClassification = ToBeClassified;
        }
        field(50203; "I2I Tax Scheme"; Code[10])
        {
            Caption = 'Tax Scheme';
            DataClassification = ToBeClassified;
        }
        field(50204; "I2I Business Process Type"; Text[100])
        {
            Caption = 'Business Process Type';
            DataClassification = ToBeClassified;
        }
        field(50205; "I2I Specification Identifier"; Text[100])
        {
            Caption = 'Specification Identifier';
            DataClassification = ToBeClassified;
        }
        field(50206; "I2I SAC Scheme"; Code[10])
        {
            Caption = 'SAC Scheme';
            DataClassification = ToBeClassified;
        }
        field(50207; "I2I Tax Currency"; Code[10])
        {
            TableRelation = Currency.Code;
            Caption = 'Tax Currency';
            DataClassification = ToBeClassified;
        }
        field(50208; "I2I County"; Code[20])
        {
            TableRelation = "I2I Counties"."I2I County Code" where("I2I Country Region Code" = field("Country/Region Code"));
            Caption = 'County';

            // Keep the standard field in step, so BC copies it to new documents and reports show it.
            trigger OnValidate()
            begin
                Rec."County" := Rec."I2I County";
            end;
        }
        field(50209; "I2I Deemed Supplies Peppol ID"; Code[20])
        {
            Caption = 'Deemed Supplies Peppol ID';
            DataClassification = ToBeClassified;
        }
        field(50210; "I2I Domestic Peppol ID"; Code[20])
        {
            Caption = 'Domestic Peppol ID';
            DataClassification = ToBeClassified;
        }
        field(50211; "I2I Exports Peppol ID"; Code[20])
        {
            Caption = 'Exports Peppol ID';
            DataClassification = ToBeClassified;
        }
    }
}
