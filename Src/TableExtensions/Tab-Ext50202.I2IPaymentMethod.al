tableextension 50202 "I2I Payment Method" extends "Payment Method"
{
    fields
    {
        field(50200; "I2I Payment Means Caption"; Enum "I2I PINT Payment Means")
        {
            Caption = 'Payment Means Caption';
            DataClassification = ToBeClassified;
            trigger OnValidate()
            begin
                if DelChr(Format(Rec."I2I Payment Means Caption"), '<>', ' ') = '' then begin
                    Clear(Rec."Payment Means Code");
                    exit;
                end;

                case Rec."I2I Payment Means Caption".AsInteger() of
                    0:
                        Clear(Rec."Payment Means Code");
                    1:
                        Rec."Payment Means Code" := '10';
                    2:
                        Rec."Payment Means Code" := '20';
                    3:
                        Rec."Payment Means Code" := '30';
                    4:
                        Rec."Payment Means Code" := '49';
                    5:
                        Rec."Payment Means Code" := '54';
                    6:
                        Rec."Payment Means Code" := '55';
                    7:
                        Rec."Payment Means Code" := '68';
                    8:
                        Rec."Payment Means Code" := '1';
                    9:
                        Rec."Payment Means Code" := '21';
                    else
                        Error(UnsupportedPaymentMeansErr);
                end;
            end;
        }
    }

    var
        UnsupportedPaymentMeansErr: Label 'The selected payment means is not supported.';
}
