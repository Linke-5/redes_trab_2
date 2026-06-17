#!/usr/bin/env python3
from scapy.all import sniff, Ether, Packet, ByteField, IntField, Raw, sendp

import sys

# classes equivalentes as structs do header de uma mensagem
class secret_t(Packet):
    name = "token"
    fields_desc = [
        IntField("secret1", 0), 
        IntField("secret2", 0), 
        IntField("secret3", 0), 
        IntField("secret4", 0)  
    ]

class msg_type(Packet):
    name = "secret"
    fields_desc = [
        ByteField("msg_type", 0)
    ]

# lendo linha de comando
try:
	modo = sys.argv[1:][0]
	porta = sys.argv[1:][1][0]
	if (modo == '-send'):
		porta_saida = sys.argv[1:][2][0]
	print(modo, porta, porta_saida)
except (IndexError):
	print("Insira um modo de execução: escuta ou escrita, e quais as portas.")
	print("Para escutar: 'sudo python3 agir_tofino.py -listen (nome da porta)'")
	print("Para enviar: 'sudo python3 agir_tofino.py -send (nome da porta de origem) (nome da porta de destino)'")
	exit(-1)

# funcoes auxiliares
ETHER_TYPE = 0x2024
def interface_virtual(numero_porta):
	if (numero_porta == '1'):
		return 'veth0'
	elif (numero_porta == '2'):
		return 'veth8'
	elif (numero_porta == '3'):
		return 'veth16'
	else:
		print("Porta e/ou interface virtual não existe.")
		exit(-1)

def tratar_pacote(pacote):
	if Ether in pacote and pacote[Ether].type == ETHER_TYPE:
		print("Pacote recebido: ")
		pacote.show()  
	if Raw in pacote:
		try:
			payload = pacote[Raw].load.decode('ascii')
		except UnicodeDecodeError:
			print(UnicodeDecodeError)

def tratar_verdadeiro_string(string):
	stringTratada = string.lower().strip()
	if (stringTratada == 'Verdadeiro' or stringTratada == 'True' or stringTratada == '1'):
		return 1
	else:
		return 0


# principal: escutar ou enviar um pacote
if (modo == '-listen'):
	print("Escutando... ")
	INTERFACE = interface_virtual(porta)
	sniff(iface=INTERFACE, prn=tratar_pacote, store=0)
elif (modo == '-send'):
	mudarSenha = tratar_verdadeiro_string(input("Digite se esse é um pacote redefinidor de senha ou não (sim ou não): "))
	secret1 = int(input("Digite o valor dos 32 bits mais significativos do secret (em decimal): "))
	secret2 = int(input("Digite o valor dos 32 bits 2° mais significativos do secret (em decimal): "))
	secret3 = int(input("Digite o valor dos 32 bits 3° mais significativos do secret (em decimal): "))
	secret4 = int(input("Digite o valor dos 32 bits menos significativos do secret (em decimal): "))
	mensagem = input("Digite a mensagem: ")	

	print("Criando pacote... ")
	print(porta)
	INTERFACE_ORIGEM = interface_virtual(porta)

	pacote = ( Ether(dst="00:00:00:00:00:0" + porta_saida, type=ETHER_TYPE) / 
			msg_type(msg_type = mudarSenha) / 
			secret_t(secret1 = secret1, secret2 = secret2, secret3 = secret3, secret4 = secret4) / 
			Raw(load=mensagem) )

	print("Pacote a ser enviado: ")
	pacote.show()

	sendp(pacote, iface=INTERFACE_ORIGEM, verbose=1)


