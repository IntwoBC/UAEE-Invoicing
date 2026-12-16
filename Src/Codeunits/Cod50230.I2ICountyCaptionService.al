codeunit 50230 "I2I County Caption Service"
{
    procedure GetCountyCaption(CountryRegionCode: Code[10]): Text
    var
        CountryRegion: Record "Country/Region";
    begin
        if CountryRegion.Get(CountryRegionCode) then
            if CountryRegion."County Name" <> '' then
                exit(CountryRegion."County Name");

        exit('County');
    end;
}
