unit TestPersistencia;

// Usa SQLite em memoria (driver do FireDAC), sem MySQL.

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework,
  FireDAC.Stan.Def, FireDAC.Stan.Async, FireDAC.DApt, FireDAC.ConsoleUI.Wait,
  FireDAC.Comp.Client, FireDAC.Phys.SQLite, FireDAC.Phys.SQLiteDef,
  FireDAC.Stan.ExprFuncs, FireDAC.Phys.SQLiteWrapper.Stat,
  un_cliente, un_persistenciaDados;

type
  // Conta as destruicoes para provar que a lista nao vaza
  TContado = class
  public
    class var Destruidos: Integer;
    destructor Destroy; override;
  end;

  [TestFixture]
  TTestEsvaziarLista = class
  public
    [Setup] procedure Preparar;
    [Test] procedure TList_LiberaCadaObjeto;
    [Test] procedure TObjectListDona_NaoLiberaDuasVezes;
    [Test] procedure TObjectListSemPosse_LiberaCadaObjeto;
    [Test] procedure ListaNil_NaoFazNada;
  end;

  [TestFixture]
  TTestPersistencia = class
  private
    FConexao: TFDConnection;
    FDados: TPersistencia<TCliente>;
    FLista: TList<TCliente>;
    procedure Gravar(Codigo: Integer; const Nome: String);
  public
    [Setup] procedure Preparar;
    [TearDown] procedure Encerrar;
    [Test] procedure Insert_GravaEGetListLe;
    [Test] procedure Edit_AlteraSoORegistroDaChave;
    [Test] procedure Delete_RemoveSoORegistroDaChave;
    [Test] procedure GetList_RecargaNaoDuplica;
    [Test] procedure GetList_CriaListaQuandoNil;
    [Test] procedure GetList_ComCondicao;
    [Test] procedure GetList_ConsultaComErroPreservaALista;
  end;

implementation

destructor TContado.Destroy;
begin
  Inc(Destruidos);
  inherited;
end;

procedure TTestEsvaziarLista.Preparar;
begin
  TContado.Destruidos := 0;
end;

procedure TTestEsvaziarLista.TList_LiberaCadaObjeto;
var
  Lista: TList<TContado>;
begin
  Lista := TList<TContado>.Create;
  try
    Lista.Add(TContado.Create);
    Lista.Add(TContado.Create);
    TPersistencia<TContado>.EsvaziarLista(Lista);
    Assert.AreEqual(2, TContado.Destruidos);
    Assert.AreEqual(0, Integer(Lista.Count));
  finally
    Lista.Free;
  end;
end;

procedure TTestEsvaziarLista.TObjectListDona_NaoLiberaDuasVezes;
var
  Lista: TObjectList<TContado>;
begin
  Lista := TObjectList<TContado>.Create(True);
  try
    Lista.Add(TContado.Create);
    TPersistencia<TContado>.EsvaziarLista(Lista);
    Assert.AreEqual(1, TContado.Destruidos);
  finally
    Lista.Free;
  end;
end;

procedure TTestEsvaziarLista.TObjectListSemPosse_LiberaCadaObjeto;
var
  Lista: TObjectList<TContado>;
begin
  Lista := TObjectList<TContado>.Create(False);
  try
    Lista.Add(TContado.Create);
    TPersistencia<TContado>.EsvaziarLista(Lista);
    Assert.AreEqual(1, TContado.Destruidos);
  finally
    Lista.Free;
  end;
end;

procedure TTestEsvaziarLista.ListaNil_NaoFazNada;
begin
  TPersistencia<TContado>.EsvaziarLista(nil);
  Assert.AreEqual(0, TContado.Destruidos);
end;

procedure TTestPersistencia.Preparar;
begin
  FConexao := TFDConnection.Create(nil);
  FConexao.DriverName := 'SQLite';
  FConexao.Params.Database := ':memory:';
  FConexao.Connected := True;
  FConexao.ExecSQL('CREATE TABLE CLIENTE (CODIGO INTEGER PRIMARY KEY, ' +
    'NOME VARCHAR(100), IDADE DOUBLE, PESO DOUBLE)');
  FDados := TPersistencia<TCliente>.Create(FConexao);
  FLista := nil;
end;

procedure TTestPersistencia.Encerrar;
begin
  TPersistencia<TCliente>.EsvaziarLista(FLista);
  FreeAndNil(FLista);
  FreeAndNil(FDados);
  FreeAndNil(FConexao);
end;

procedure TTestPersistencia.Gravar(Codigo: Integer; const Nome: String);
var
  C: TCliente;
begin
  C := TCliente.Create;
  try
    C.Codigo := Codigo;
    C.Nome   := Nome;
    C.Idade  := 30;
    C.Peso   := 60.5;
    FDados.Insert(C);
  finally
    C.Free;
  end;
end;

procedure TTestPersistencia.Insert_GravaEGetListLe;
begin
  Gravar(1, 'Ana');
  FDados.GetListDaBase(FLista);
  Assert.AreEqual(1, Integer(FLista.Count));
  Assert.AreEqual(1, FLista[0].Codigo);
  Assert.AreEqual('Ana', FLista[0].Nome);
  Assert.AreEqual(Double(30), FLista[0].Idade, 0.001);
  Assert.AreEqual(Double(60.5), FLista[0].Peso, 0.001);
end;

procedure TTestPersistencia.Edit_AlteraSoORegistroDaChave;
begin
  Gravar(1, 'Ana');
  Gravar(2, 'Bia');
  FDados.GetListDaBase(FLista, 'CODIGO = 2');
  FLista[0].Nome := 'Bruna';
  FDados.Edit(FLista[0]);

  FDados.GetListDaBase(FLista, '1 = 1 ORDER BY CODIGO');
  Assert.AreEqual('Ana', FLista[0].Nome);
  Assert.AreEqual('Bruna', FLista[1].Nome);
end;

procedure TTestPersistencia.Delete_RemoveSoORegistroDaChave;
begin
  Gravar(1, 'Ana');
  Gravar(2, 'Bia');
  FDados.GetListDaBase(FLista, 'CODIGO = 1');
  FDados.Delete(FLista[0]);

  FDados.GetListDaBase(FLista);
  Assert.AreEqual(1, Integer(FLista.Count));
  Assert.AreEqual('Bia', FLista[0].Nome);
end;

procedure TTestPersistencia.GetList_RecargaNaoDuplica;
begin
  Gravar(1, 'Ana');
  FDados.GetListDaBase(FLista);
  FDados.GetListDaBase(FLista);
  Assert.AreEqual(1, Integer(FLista.Count));
end;

procedure TTestPersistencia.GetList_CriaListaQuandoNil;
begin
  FDados.GetListDaBase(FLista);
  Assert.IsNotNull(FLista);
  Assert.AreEqual(0, Integer(FLista.Count));
end;

procedure TTestPersistencia.GetList_ComCondicao;
begin
  Gravar(1, 'Ana');
  Gravar(2, 'Bia');
  FDados.GetListDaBase(FLista, 'CODIGO > 1');
  Assert.AreEqual(1, Integer(FLista.Count));
  Assert.AreEqual(2, FLista[0].Codigo);
end;

procedure TTestPersistencia.GetList_ConsultaComErroPreservaALista;
begin
  Gravar(1, 'Ana');
  FDados.GetListDaBase(FLista);
  Assert.WillRaise(
    procedure
    begin
      FDados.GetListDaBase(FLista, 'COLUNA_INEXISTENTE = 1');
    end);
  Assert.AreEqual(1, Integer(FLista.Count));
  Assert.AreEqual('Ana', FLista[0].Nome);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestEsvaziarLista);
  TDUnitX.RegisterTestFixture(TTestPersistencia);

end.
