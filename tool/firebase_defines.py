"""Lê google-services.json e imprime os --dart-define do Firebase para o
pacote informado. Sem o arquivo (ou sem o app cadastrado nele), não imprime
nada e o app abre avisando que falta ligar o Firebase."""
import json, os, sys

pacote = sys.argv[1]
texto = os.environ.get("GSJ", "").strip()
if not texto and os.path.exists("google-services.json"):
    texto = open("google-services.json", encoding="utf-8").read()
if not texto:
    print("::warning::Sem google-services.json: o app vai abrir avisando que falta ligar o Firebase.", file=sys.stderr)
    sys.exit(0)
d = json.loads(texto)
info = d["project_info"]
cliente = None
for c in d.get("client", []):
    if c["client_info"]["android_client_info"]["package_name"] == pacote:
        cliente = c
if cliente is None:
    print(f"::warning::O google-services.json não tem o app {pacote}. Cadastre esse pacote no Firebase e baixe o arquivo de novo.", file=sys.stderr)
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
