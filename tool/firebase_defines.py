"""Lê google-services.json e imprime os --dart-define do Firebase para o
pacote informado. Sem o arquivo (ou sem o app cadastrado nele), não imprime
nada e o app abre avisando que falta ligar o Firebase."""
import base64, json, os, sys

def aviso(msg):
    print(f"::warning::{msg}", file=sys.stderr)

def ler(texto):
    """Aceita o JSON puro, com texto extra antes/depois ou em base64."""
    candidatos = [texto.strip().lstrip("\ufeff")]
    try:
        candidatos.append(base64.b64decode("".join(texto.split()), validate=True).decode("utf-8").strip().lstrip("\ufeff"))
    except Exception:
        pass
    for t in candidatos:
        i, f = t.find("{"), t.rfind("}")
        for pedaco in (t, t[i:f + 1] if i != -1 and f > i else ""):
            try:
                return json.loads(pedaco)
            except ValueError:
                pass
    return None

pacote = sys.argv[1]
texto = os.environ.get("GSJ", "").strip()
origem = "secret GOOGLE_SERVICES_JSON"
# o arquivo pode ter sido enviado na raiz do repositório ou dentro de lib/
ARQ = next((c for c in ("google-services.json", "lib/google-services.json",
                        "android/app/google-services.json") if os.path.exists(c)), None)
if not texto and ARQ:
    texto = open(ARQ, encoding="utf-8").read()
    origem = "arquivo " + ARQ
if not texto:
    aviso("Sem google-services.json: o app vai abrir avisando que falta ligar o Firebase.")
    sys.exit(0)
d = ler(texto)
if (not isinstance(d, dict) or "project_info" not in d) and origem.startswith("secret") and ARQ:
    # o secret está errado, mas tem o arquivo enviado no repositório: usa o arquivo
    texto = open(ARQ, encoding="utf-8").read()
    origem = "arquivo " + ARQ
    d = ler(texto)
if not isinstance(d, dict) or "project_info" not in d:
    aviso(f"O {origem} não é um google-services.json válido (tem {len(texto)} caracteres e "
          f"{'começa' if texto.lstrip().startswith('{') else 'não começa'} com chave). "
          "Cole o conteúdo inteiro do arquivo, do primeiro { ao último }. O app sai sem Firebase.")
    sys.exit(0)
info = d["project_info"]
cliente = None
for c in d.get("client", []):
    if c.get("client_info", {}).get("android_client_info", {}).get("package_name") == pacote:
        cliente = c
if cliente is None:
    achados = [c.get("client_info", {}).get("android_client_info", {}).get("package_name", "?") for c in d.get("client", [])]
    aviso(f"O google-services.json (projeto {info.get('project_id')}) não tem o app {pacote}; tem: {', '.join(achados) or 'nenhum'}. "
          "Cadastre esse pacote no Firebase e baixe o arquivo de novo.")
    sys.exit(0)
vals = {
    "FB_API_KEY": cliente["api_key"][0]["current_key"],
    "FB_APP_ID": cliente["client_info"]["mobilesdk_app_id"],
    "FB_SENDER_ID": info.get("project_number", ""),
    "FB_PROJECT_ID": info["project_id"],
    "FB_BUCKET": info.get("storage_bucket", ""),
}
print(" ".join(f"--dart-define={k}={v}" for k, v in vals.items()))
print(f"::notice::Firebase ligado: projeto {info['project_id']}", file=sys.stderr)
