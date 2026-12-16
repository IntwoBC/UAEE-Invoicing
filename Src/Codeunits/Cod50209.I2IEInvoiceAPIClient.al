codeunit 50209 "I2I E-Invoice API Client"
{

    procedure SendRequest(Method: Text; RelativePath: Text; RequestBody: Text; ExtraHeaders: Dictionary of [Text, Text]; var ResponseText: Text): Integer
    var
        Setup: Record "I2I E-Invoice Setup";
    begin
        GetSetup(Setup);
        AddSetupHeaders(Setup, ExtraHeaders);
        if DelChr(Setup.GetClientSecret(), '<>', ' ') = '' then
            Error(NoApiKeyErr);
        exit(SendWithApiKey(BuildUri(Setup, RelativePath), Method, RequestBody, ExtraHeaders, Setup.GetClientSecret(), GetTimeout(Setup), ResponseText));
    end;

    procedure SubmitDocument(RequestBody: Text; var ResponseText: Text): Integer
    var
        Setup: Record "I2I E-Invoice Setup";
        ExtraHeaders: Dictionary of [Text, Text];
        SubmitPath: Text;
    begin
        GetSetup(Setup);
        SubmitPath := DelChr(Setup."I2I Submit Path", '<>', ' ');
        if SubmitPath = '' then
            SubmitPath := UnifyPathTxt;
        exit(SendRequest('POST', SubmitPath, RequestBody, ExtraHeaders, ResponseText));
    end;

    procedure GetDocumentStatus(DocumentId: Text; var ResponseText: Text): Integer
    var
        Setup: Record "I2I E-Invoice Setup";
        ExtraHeaders: Dictionary of [Text, Text];
        StatusPath: Text;
        HTTPStatusCode: Integer;
    begin
        GetSetup(Setup);
        StatusPath := DelChr(Setup."I2I Status Path", '<>', ' ');
        if StatusPath = '' then
            StatusPath := StrSubstNo(DocumentStatusPathTxt, DocumentId)
        else
            if StrPos(StatusPath, '%1') > 0 then
                StatusPath := StrSubstNo(StatusPath, DocumentId)
            else
                StatusPath := DelChr(StatusPath, '>', '/') + '/' + DocumentId + '?type=sales';
        HTTPStatusCode := SendRequest('GET', StatusPath, '', ExtraHeaders, ResponseText);
        if HTTPStatusCode = 200 then
            ResponseText := NormalizeJson(ResponseText);
        exit(HTTPStatusCode);
    end;

    procedure NormalizeJson(ResponseText: Text): Text
    var
        JsonCheck: JsonObject;
        Cleaned: TextBuilder;
        Trimmed: Text;
        StartPos: Integer;
        EndPos: Integer;
        Position: Integer;
    begin
        if JsonCheck.ReadFrom(ResponseText) then
            exit(ResponseText);
        StartPos := StrPos(ResponseText, '{');
        EndPos := ResponseText.LastIndexOf('}');
        if (StartPos = 0) or (EndPos < StartPos) then
            exit(ResponseText);
        Trimmed := CopyStr(ResponseText, StartPos, EndPos - StartPos + 1);
        for Position := 1 to StrLen(Trimmed) do
            if Trimmed[Position] < 32 then
                Cleaned.Append(' ')
            else
                Cleaned.Append(Trimmed[Position]);
        exit(Cleaned.ToText());
    end;

    local procedure SendWithApiKey(RequestUri: Text; Method: Text; RequestBody: Text; ExtraHeaders: Dictionary of [Text, Text]; ApiKey: Text; TimeoutMs: Integer; var ResponseText: Text): Integer
    var
        Client: HttpClient;
        HttpRequest: HttpRequestMessage;
        HttpResponse: HttpResponseMessage;
        RequestHeaders: HttpHeaders;
        RequestContent: HttpContent;
        ContentHeaders: HttpHeaders;
        HeaderKey: Text;
        HeaderValue: Text;
    begin
        Client.Timeout := TimeoutMs;
        HttpRequest.Method := Method;
        HttpRequest.SetRequestUri(RequestUri);
        HttpRequest.GetHeaders(RequestHeaders);
        RequestHeaders.Add('Authorization', 'Bearer ' + ApiKey);
        if not ExtraHeaders.ContainsKey('new-api') then
            RequestHeaders.Add('new-api', 'true');
        RequestHeaders.Add('Accept', 'application/json');
        RequestHeaders.TryAddWithoutValidation('User-Agent', UserAgentTxt);

        foreach HeaderKey in ExtraHeaders.Keys() do begin
            ExtraHeaders.Get(HeaderKey, HeaderValue);
            if RequestHeaders.Contains(HeaderKey) then
                RequestHeaders.Remove(HeaderKey);
            RequestHeaders.Add(HeaderKey, HeaderValue);
        end;

        if RequestBody <> '' then begin
            RequestContent.WriteFrom(RequestBody);
            RequestContent.GetHeaders(ContentHeaders);
            ContentHeaders.Clear();
            ContentHeaders.Add('Content-Type', 'application/json');
            HttpRequest.Content := RequestContent;
        end;

        if not Client.Send(HttpRequest, HttpResponse) then
            Error(ConnectionErr, RequestUri, GetLastErrorText());

        HttpResponse.Content.ReadAs(ResponseText);
        exit(HttpResponse.HttpStatusCode());
    end;

    procedure TestConnection(var ResultText: Text): Boolean
    var
        Setup: Record "I2I E-Invoice Setup";
        ResponseText: Text;
        HTTPStatusCode: Integer;
    begin
        GetSetup(Setup);
        ClearLastError();
        if not TryGetStatus(ConnectionTestDocumentIdTxt, ResponseText, HTTPStatusCode) then begin
            ResultText := ExplainRuntimeError(GetLastErrorText());
            exit(false);
        end;
        case HTTPStatusCode of
            200, 400, 404, 422:
                begin
                    ResultText := StrSubstNo(ConnectionOkTxt, Setup."I2I Environment", BuildUri(Setup, ''), HTTPStatusCode);
                    exit(true);
                end;
        end;
        ResultText := ExplainHttpFailure(HTTPStatusCode, ResponseText);
        exit(false);
    end;

    [TryFunction]
    local procedure TryGetStatus(DocumentId: Text; var ResponseText: Text; var HTTPStatusCode: Integer)
    begin
        HTTPStatusCode := GetDocumentStatus(DocumentId, ResponseText);
    end;

    procedure ExplainRuntimeError(ErrorText: Text): Text
    var
        Setup: Record "I2I E-Invoice Setup";
        LowerText: Text;
    begin
        LowerText := LowerCase(ErrorText);
        if LowerText.Contains('blocked') or LowerText.Contains('allowhttpclientrequests') or LowerText.Contains('httpclient request') then
            exit(StrSubstNo(BlockedExplainTxt, ErrorText));
        if LowerText.Contains('timed out') or LowerText.Contains('timeout') or LowerText.Contains('task was canceled') then begin
            if not Setup.Get() then
                Clear(Setup);
            exit(StrSubstNo(TimeoutExplainTxt, GetTimeout(Setup) div 1000, ErrorText));
        end;
        if LowerText.Contains('could not reach complyance') then
            exit(StrSubstNo(ConnectionExplainTxt, ErrorText));
        exit(ErrorText);
    end;

    procedure ExplainHttpFailure(HTTPStatusCode: Integer; ResponseText: Text): Text
    var
        Setup: Record "I2I E-Invoice Setup";
        Explanation: Text;
        ApiMessage: Text;
    begin
        if not Setup.Get() then
            Clear(Setup);
        ApiMessage := ReadApiMessage(ResponseText);
        case true of
            HTTPStatusCode = 0:
                Explanation := StrSubstNo(NoResponseExplainTxt, HTTPStatusCode);
            HTTPStatusCode = 400:
                Explanation := StrSubstNo(BadRequestExplainTxt, HTTPStatusCode);
            HTTPStatusCode = 401:
                Explanation := StrSubstNo(UnauthorizedExplainTxt, HTTPStatusCode, Setup."I2I Environment");
            HTTPStatusCode = 403:
                if IsHtmlAnswer(ResponseText) then
                    Explanation := StrSubstNo(FirewallBlockedExplainTxt, HTTPStatusCode)
                else
                    Explanation := StrSubstNo(ForbiddenExplainTxt, HTTPStatusCode);
            HTTPStatusCode = 404:
                Explanation := StrSubstNo(NotFoundExplainTxt, HTTPStatusCode);
            HTTPStatusCode = 408:
                Explanation := StrSubstNo(TimeoutExplainTxt, GetTimeout(Setup) div 1000, '(HTTP 408)');
            HTTPStatusCode = 412:
                if LowerCase(ResponseText).Contains('mapping_not_found') then
                    Explanation := StrSubstNo(MappingNotFoundExplainTxt, HTTPStatusCode, Helper.GetSourceText(Setup), Setup."I2I Environment")
                else
                    Explanation := StrSubstNo(PreconditionExplainTxt, HTTPStatusCode);
            HTTPStatusCode = 413:
                Explanation := StrSubstNo(TooLargeExplainTxt, HTTPStatusCode);
            HTTPStatusCode = 415:
                Explanation := StrSubstNo(ContentTypeExplainTxt, HTTPStatusCode);
            HTTPStatusCode = 429:
                Explanation := StrSubstNo(RateLimitExplainTxt, HTTPStatusCode);
            HTTPStatusCode >= 500:
                Explanation := StrSubstNo(ServerErrorExplainTxt, HTTPStatusCode);
            else
                Explanation := StrSubstNo(OtherStatusExplainTxt, HTTPStatusCode);
        end;
        if ApiMessage <> '' then
            Explanation += StrSubstNo(ComplyanceSaidTxt, ApiMessage);
        exit(Explanation);
    end;

    local procedure IsHtmlAnswer(ResponseText: Text): Boolean
    begin
        exit(LowerCase(ResponseText).Contains('<html'));
    end;

    local procedure ReadApiMessage(ResponseText: Text): Text
    var
        ResponseJson: JsonObject;
        Token: JsonToken;
        Result: Text;
    begin
        if IsHtmlAnswer(ResponseText) then
            exit(HtmlAnswerTxt);
        if not ResponseJson.ReadFrom(ResponseText) then
            exit(CopyStr(ResponseText, 1, 500));
        if ResponseJson.Get('message', Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    Result := Token.AsValue().AsText();
        if ResponseJson.Get('reason', Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    Result += ' (' + Token.AsValue().AsText() + ')';
        exit(Result);
    end;

    local procedure GetTimeout(Setup: Record "I2I E-Invoice Setup"): Integer
    begin
        if Setup."I2I Timeout (ms)" > 0 then
            exit(Setup."I2I Timeout (ms)");
        exit(60000);
    end;

    local procedure AddSetupHeaders(Setup: Record "I2I E-Invoice Setup"; var ExtraHeaders: Dictionary of [Text, Text])
    var
        Pairs: List of [Text];
        Pair: Text;
        HeaderName: Text;
        HeaderValue: Text;
        Position: Integer;
    begin
        if DelChr(Setup."I2I Extra Headers", '<>', ' ') = '' then
            exit;
        Pairs := Setup."I2I Extra Headers".Split(';');
        foreach Pair in Pairs do begin
            Position := StrPos(Pair, ':');
            if Position > 1 then begin
                HeaderName := LowerCase(DelChr(CopyStr(Pair, 1, Position - 1), '<>', ' '));
                HeaderValue := DelChr(CopyStr(Pair, Position + 1), '<>', ' ');
                if (HeaderName <> '') and (HeaderName <> 'authorization') then
                    ExtraHeaders.Set(HeaderName, HeaderValue);
            end;
        end;
    end;

    local procedure BuildUri(Setup: Record "I2I E-Invoice Setup"; RelativePath: Text): Text
    var
        BaseUrl: Text;
    begin
        BaseUrl := DelChr(Setup."I2I Base URL", '<>', ' ');
        if BaseUrl = '' then
            BaseUrl := DefaultBaseUrlTxt;
        BaseUrl := DelChr(BaseUrl, '>', '/');
        exit(BaseUrl + RelativePath);
    end;

    local procedure GetSetup(var Setup: Record "I2I E-Invoice Setup")
    begin
        if not Setup.Get() then
            Error(SetupMissingMsg);
    end;

    var
        ConnectionTestDocumentIdTxt: Label 'bc-connection-test', Locked = true;
        ConnectionOkTxt: Label 'Connection OK. Complyance accepted the API key (Environment %1, %2). Test answer: HTTP %3 - the test document does not exist, which is expected.', Comment = '%1 = environment, %2 = base URL, %3 = HTTP status';
        ConnectionErr: Label 'Business Central could not reach Complyance at %1. %2', Comment = '%1 = URL, %2 = runtime error';
        NoApiKeyErr: Label 'No API key is stored. Open E-Invoice Setup and enter the Complyance API key for this environment.';
        BlockedExplainTxt: Label 'Business Central blocked the call to Complyance. Sandbox environments block outgoing calls from extensions by default: open Extension Management, select the e-invoicing extension, choose Configure and turn on Allow HttpClient Requests. Details: %1', Comment = '%1 = runtime error';
        TimeoutExplainTxt: Label 'Complyance did not answer within %1 seconds. Try again later, or raise Timeout (ms) on E-Invoice Setup. %2', Comment = '%1 = seconds, %2 = details';
        ConnectionExplainTxt: Label '%1 Check Base URL on E-Invoice Setup (https://prod.gets.complyance.io, without a path) and the internet connection of the environment.', Comment = '%1 = runtime error';
        NoResponseExplainTxt: Label 'No answer was received from Complyance (HTTP %1). The document is retried automatically.', Comment = '%1 = HTTP status';
        BadRequestExplainTxt: Label 'Complyance could not read the request (HTTP %1). Check Submit Path and Extra Headers on E-Invoice Setup.', Comment = '%1 = HTTP status';
        UnauthorizedExplainTxt: Label 'The API key was not accepted (HTTP %1). Enter the API key again on E-Invoice Setup and make sure it belongs to the same environment (%2).', Comment = '%1 = HTTP status, %2 = environment';
        FirewallBlockedExplainTxt: Label 'The web firewall in front of Complyance refused the request before it reached the API (HTTP %1), so the API key was not checked. Compare with a request that works in Postman (headers, Base URL); if it still fails, send the Response JSON from Log Entries to Complyance support.', Comment = '%1 = HTTP status';
        UserAgentTxt: Label 'Aditum-BC-EInvoicing/1.0', Locked = true;
        ForbiddenExplainTxt: Label 'The API key may not submit documents (HTTP %1). In the Complyance portal, give the key Write scope or create a new key.', Comment = '%1 = HTTP status';
        NotFoundExplainTxt: Label 'The Complyance address was not found (HTTP %1). Clear Submit Path and Status Path on E-Invoice Setup to use the defaults.', Comment = '%1 = HTTP status';
        MappingNotFoundExplainTxt: Label 'Complyance has no field mapping for source "%2" (HTTP %1). Source Name and Source Version on E-Invoice Setup must match the source linked to the UAE mapping in the Complyance portal, and the source must be linked for %3.', Comment = '%1 = HTTP status, %2 = source name:version, %3 = environment';
        PreconditionExplainTxt: Label 'Complyance refused the request (HTTP %1).', Comment = '%1 = HTTP status';
        TooLargeExplainTxt: Label 'The document is too large for Complyance (HTTP %1).', Comment = '%1 = HTTP status';
        ContentTypeExplainTxt: Label 'Complyance did not accept the content type (HTTP %1). Remove any Content-Type entry from Extra Headers on E-Invoice Setup.', Comment = '%1 = HTTP status';
        RateLimitExplainTxt: Label 'Complyance is limiting the number of calls (HTTP %1). The document is retried automatically.', Comment = '%1 = HTTP status';
        ServerErrorExplainTxt: Label 'Complyance had a problem on its side (HTTP %1). The document is retried automatically; if it keeps failing, contact Complyance support.', Comment = '%1 = HTTP status';
        OtherStatusExplainTxt: Label 'Complyance answered with HTTP status %1.', Comment = '%1 = HTTP status';
        ComplyanceSaidTxt: Label ' Complyance said: %1', Comment = '%1 = message from Complyance';
        HtmlAnswerTxt: Label 'the web server answered with an HTML error page, so the request did not reach the API';
        Helper: Codeunit "I2I E-Inv. Data Helper";
        SetupMissingMsg: Label 'E-Invoice setup has not been configured.';
        DefaultBaseUrlTxt: Label 'https://prod.gets.complyance.io', Locked = true;
        UnifyPathTxt: Label '/api/v3/unify', Locked = true;
        DocumentStatusPathTxt: Label '/api/v3/documents/%1?type=sales', Locked = true;
}
