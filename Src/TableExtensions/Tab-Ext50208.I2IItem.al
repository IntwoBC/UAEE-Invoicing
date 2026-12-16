tableextension 50208 "I2I Item" extends Item
{
    fields
    {
        field(50200; "I2I SAC Code"; Code[20])
        {
            Caption = 'SAC Code';
            DataClassification = ToBeClassified;
            trigger OnValidate()
            begin
                if (Rec.Type <> Rec.Type::Service) and (Rec."I2I SAC Code" <> '') then
                    Error(SACCodeRequiresServiceItemErr);
            end;
        }
        modify(Type)
        {
            trigger OnAfterValidate()
            begin
                if Rec.Type <> Rec.Type::Service then
                    Clear(Rec."I2I SAC Code");
            end;
        }
    }

    var
        SACCodeRequiresServiceItemErr: Label 'SAC Code can only be specified for service items.';
}
