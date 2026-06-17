import subprocess
import sys
import time

"""

IMPORTANTE: rodar com sudo

"""

testes = [
    ("1", "3", "1\n10\n10\n10\n10\nMensagem para gravar senha inicial = 10101010", "", "", ""),
    ("1", "3", "0\n10\n10\n10\n10\nMensagem que deve passar através da porta 1 e chegar na porta 3", "00:00:00:00:00:00 (oui Ethernet) > 00:00:00:00:00:03 (oui Ethernet), ethertype Unknown (0x2024), length 95", "1", "3"),
    ("1", "3", "0\n11\n10\n10\n10\nMensagem que não deve passar por causa da senha errada", "", "", ""),
    ("1", "2", "0\n10\n10\n11\n10\nMensagem que não deve passar por causa da senha errada no terceiro número", "", "", ""),
    ("3", "2", "0\n10\n10\n10\n10\nMensagem que deve passar através da porta 3 e chegar na porta 2", "00:00:00:00:00:00 (oui Ethernet) > 00:00:00:00:00:02 (oui Ethernet), ethertype Unknown (0x2024), length 95", "3", "2"),
    ("1", "2", "1\n11\n10\n10\n11\nMensagem redefine a senha = 11101011", "", "", ""),
    ("2", "1", "0\n10\n10\n10\n10\nMensagem que contém a senha antiga, não deve passar pois está errada", "", "", ""),
    ("2", "1", "0\n11\n10\n10\n11\nMensagem que contém a senha nova, deve passar através da porta 2 e chegar na porta 1", "00:00:00:00:00:00 (oui Ethernet) > 00:00:00:00:00:01 (oui Ethernet), ethertype Unknown (0x2024), length 117", "2", "1"),
    ("1", "2", "MEnsaGEM cohm F0rmato Errado, nao deve passar", "", "", "")
]

def interface_virtual(numero_porta):
	if (numero_porta == '1'):
		return 'veth0'
	elif (numero_porta == '2'):
		return 'veth8'
	elif (numero_porta == '3'):
		return 'veth16'

for numero_teste, (porta_origem, porta_destino, entrada, saida_tecnica_esperada, saida_mensagem_esperada_1, saida_mensagem_esperada_2) in enumerate(testes, 1):
	try:            
		processo_listen = subprocess.Popen(
			["sudo", "tcpdump", "-c", "1", "-i", interface_virtual(porta_destino)],
			stdout=subprocess.PIPE,
			stderr=subprocess.DEVNULL,
			text=True,
		)

		processo_send = subprocess.run(
			["sudo", sys.executable, "agir_tofino.py", "-send", porta_origem, porta_destino],
			input=entrada,
			capture_output=True,
			text=True,
		)

		try:
			saida_listen, _ = processo_listen.communicate(timeout=7)
		except:
			saida_listen = ""

		if (saida_tecnica_esperada in saida_listen and saida_mensagem_esperada_1 in saida_listen and saida_mensagem_esperada_2 in saida_listen):
			print(f"Teste {numero_teste}: Certo")
		else:
			print(f"Teste {numero_teste}: Errado")
		processo_listen.terminate()
	except Exception as e:
		print(e)
		print(f"Teste {numero_teste}: Errado")
		processo_listen.terminate()

