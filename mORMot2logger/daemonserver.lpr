program daemonserver;

{$I mormot.defines.inc}

uses
  {$I mormot.uses.inc}
  mormot.core.base,
  mormot.core.os,
  mormot.core.log,
  mormot.app.daemon,
  mormot.rest.http.server,
  mormotdatamodelserver;

type
  TMyDaemonSettings = class(TSynDaemonSettings)
  private
    fPort:RawUTF8;
  published
    property Port: RawUtf8 read fPort write fPort;
  end;

  TRestDaemon = class(TSynDaemon)
  private
    fLog: TSynLogFamily;
    ServiceServer: TDataServer;
    fHttpServer : TRestHttpServer;
  protected
  public
    destructor Destroy; override;
    procedure Start; override;
    procedure Stop; override;
  end;


procedure TRestDaemon.Start;
var
  Port: RawUtf8;
begin
  Port := (Settings as TMyDaemonSettings).Port;
  if Port = '' then
    Port := '8890';

  fLog.Add.Log(sllInfo, 'Starting fpcupdeluxe server on port %', [Port]);

  ServiceServer := TDataServer.Create(WorkFolderName);

  // Create HTTP server
  fHttpServer := TRestHttpServer.Create(
    Port,
    [ServiceServer],
    '+',  // domain name
    HTTP_DEFAULT_MODE,
    32    // thread pool size
  );

  // Enable CORS for web clients
  fHttpServer.AccessControlAllowOrigin := '*';

  fLog.Add.Log(sllInfo, 'Fpcupdeluxe server initialized');
end;

procedure TRestDaemon.Stop;
begin
  fLog.Add.Log(sllInfo, 'Stopping fpcupdeluxe server...');
  if Assigned(fHttpServer) then fHttpServer.Destroy;
  fHttpServer:=nil;
  if Assigned(ServiceServer) then ServiceServer.Destroy;
  ServiceServer:=nil;
end;

destructor TRestDaemon.Destroy;
begin
  if Assigned(fHttpServer) then fHttpServer.Destroy;
  fHttpServer:=nil;
  if Assigned(ServiceServer) then ServiceServer.Destroy;
  ServiceServer:=nil;
  inherited;
end;

var
  Daemon: TRestDaemon;
begin
  {$ifdef CPUAARCH64}
  mormot.core.base.crc32   := @crc32fast;
  mormot.core.base.adler32 := @adler32fast;
  {$endif}

  Daemon := TRestDaemon.Create(
    TMyDaemonSettings, Executable.ProgramFilePath, '', '');
  try
    // configure global logging
    TSynLog.Family.Level := LOG_ERR;
    //TSynLog.Family.Level := LOG_ALL;
    TSynLog.Family.EchoToConsole := LOG_NFO;
    //TSynLog.Family.EchoToConsole := LOG_ALL;
    Daemon.CommandLine;    // <— replaces CheckParameters
  finally
    Daemon.Free;
  end;
end.

