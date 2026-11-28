unit jukelinux1;

{ Tela principal da JukeLinux Nova.
  Recria a unit jukelinux1.pas da JukeLinux original (versão de 19/01/2018). O formulário (jukelinux1.lfm) é o da
  original, extraído do binário; os campos e eventos publicados vêm de jukelinux1_form.inc (gerar_unit.py).
  As rotinas e os eventos vêm do código descompilado, traduzidos por ferramentas/extracao/gerar_rotinas.py para
  jukelinux1_rotinas.inc, com as variáveis globais da original em globais.inc (globais.py). Uma rotina reescrita à
  mão aqui sai do arquivo gerado na próxima geração.
  Os nomes das rotinas seguem os da original (referencia/funcoes.txt) para comparar lado a lado. }

{$mode objfpc}{$H+}
{$goto on}  // o código descompilado usa goto em alguns laços

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, ComCtrls, FileCtrl, ShellCtrls,
  MPlayerCtrl;

const
  { A original só roda nesta pasta ("O Software Roda Somente na Pasta //home/jkb/jukelinux/"). }
  PASTA_JUKELINUX = '/home/jkb/jukelinux/';

type

  { TForm1 }

  TForm1 = class(TForm)
  {$I jukelinux1_form.inc}
  end;

var
  Form1: TForm1;

{ Liga o Pix se houver pix.txt na pasta da jukebox (rotina da Nova, em nova.inc). Chamar depois de criar o Form1. }
procedure Nova_Inicia_Pix;
{ Confere a licença e, sem licença válida, põe a tela de ativação da original por cima (nova.inc). }
procedure Nova_Inicia_Licenca;
{ Antes de criar o Form1: cria na pasta da jukebox o que uma máquina nova não tem (nova.inc). }
procedure Nova_Prepara_Pasta;
{ Antes de criar o Form1: roda o preparar-cds.sh, que cria o ritmo e as capas das pastas de CD novas (nova.inc). }
procedure Nova_Prepara_Cds;
{ Pesquisa de músicas pelas teclas da jukebox (nova.inc). Chamar depois de criar o Form1. }
procedure Nova_Inicia_Pesquisa;

implementation

uses
  Types, Process, FileUtil, Variants, LCLType, DateUtils, BaseUnix, Pix, PixTela, MusicaCifra, Licenca;

{$R *.lfm}

{$I globais.inc}

{$I nova_decl.inc}

{$I jukelinux1_rotinas.inc}

{$I nova.inc}

{$I jukelinux1_eventos.inc}

end.
