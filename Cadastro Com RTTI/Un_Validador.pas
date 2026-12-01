unit UN_Validador;

interface

uses
  System.Classes, RTTI, Un_CustomAttributes, System.SysUtils, Un_Helper.RTTI;

type
  TValidador = class
  public
    class procedure validarClasse(classe: TObject; e: TStrings); static;
  end;

implementation

class procedure TValidador.validarClasse(classe: TObject; e: TStrings);
var
  Contexto: TRttiContext;
  Tipo: TRttiType;
  Propriedade: TRttiProperty;
begin
  if Classe = nil then
    raise EArgumentException.Create('O objeto para validar nao pode ser nil');
  if e = nil then
    raise EArgumentNilException.Create('A lista de erros nao pode ser nil');

  e.Clear;
  Contexto := TRttiContext.Create;
  Tipo     := Contexto.GetType(classe.ClassType);

  for propriedade in tipo.GetProperties do
  begin

    if propriedade.getAttribute(ANotNull)<> nil then
    begin
      if (propriedade.GetValue(classe).ToString = '') then
          e.Add('O Campo '+ propriedade.Name+' Não foi informado!');

      if (propriedade.GetValue(classe).ToString = '0') then
        e.Add('O Campo '+ propriedade.Name+' Não pode ser Zero!');

      if (propriedade.GetValue(classe).ToString = '30/12/1899') then
        e.Add('É obrigatório informar uma data válida para '+propriedade.Name);
    end;
  end;
end;

end.
