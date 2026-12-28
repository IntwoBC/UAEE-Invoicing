codeunit 50201 "I2I E-Inv. JSON Export"
{
    procedure ExportJSON(DocumentNo: Code[20]; DocumentType: Enum "Sales Document Type")
    var
        TempBlob: Codeunit "Temp Blob";
        JSONBuilder: Codeunit "I2I E-Inv. JSON Builder";
        ErrorDisplay: Codeunit "I2I E-Inv. Error Display";
        InStream: InStream;
        OutStream: OutStream;
        FileName: Text;
        JSONText: Text;
        Helper: Codeunit "I2I E-Inv. Data Helper";
    begin
        Helper.TestDocumentInScope(DocumentType, DocumentNo);
        if not ErrorDisplay.CheckPostedDocument(DocumentType, DocumentNo) then
            exit;
        JSONText := JSONBuilder.BuildJSON(DocumentNo, DocumentType);
        TempBlob.CreateOutStream(OutStream, TextEncoding::UTF8);
        OutStream.WriteText(JSONText);
        TempBlob.CreateInStream(InStream, TextEncoding::UTF8);
        FileName := DocumentNo + '.json';
        DownloadFromStream(InStream, '', '', '', FileName);
    end;
}
