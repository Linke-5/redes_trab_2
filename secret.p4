#include <core.p4>
#if __TARGET_TOFINO__ == 3
#include <t3na.p4>
#elif __TARGET_TOFINO__ == 2
#include <t2na.p4>
#else
#include <tna.p4>
#endif

#include "headers.p4"
#include "parser.p4"


/* ===================================================== Ingress ===================================================== */


control SwitchIngress(
    /* User */
    inout header_t      hdr,
    inout metadata_t    meta,
    /* Intrinsic */
    in ingress_intrinsic_metadata_t                     ig_intr_md,
    in ingress_intrinsic_metadata_from_parser_t         ig_prsr_md,
    inout ingress_intrinsic_metadata_for_deparser_t     ig_dprsr_md,
    inout ingress_intrinsic_metadata_for_tm_t           ig_tm_md)
{
    /* Forward */
    action hit(PortId_t port) {
        ig_tm_md.ucast_egress_port = port;
    }

    action miss(bit<3> drop) {
        ig_dprsr_md.drop_ctl = drop;
    }

    table forward {
        key = {
            hdr.ethernet.dst_addr : exact;
        }

        actions = {
            hit;
            @defaultonly miss;
        }

        const default_action = miss(0x1);
        size = 1024;
    }

    /* 
    Cria um registrador no formato:
        Register <tipo de dado armazenado, tamanho do indexador> (quantas entradas)
    No caso abaixo cria um registrador com uma entrada, indexado por 1 bit e valores de 32 bits.
    DICA: o mesmo registrador não pode ser acessado mais de uma vez por pacote, e armazenam valores
    de no máximo 32 bits, utilize multiplos registradores
    */

    Register<bit<32>, bit<1>> (1) secret_values_r1;
    Register<bit<32>, bit<1>> (1) secret_values_r2;
    Register<bit<32>, bit<1>> (1) secret_values_r3;
    Register<bit<32>, bit<1>> (1) secret_values_r4;

    // mudei para 8 pq a gente nao precisa de 32 bits para representar 0 e 1
    const bit<8> TRAVEL_PACKET = 0;
    const bit<8> SECRET_PACKET = 1;

    /*
    RegisterAction<bit<32>, _, bit<1>> read_last_verify_update_secret_register = {
	void apply(inout bit<32> register_value, inout bit<32> secret_value, out bit<32> last) {
	    if (register_value == secret_value) {
	    	last = 1;
	    } else {
	   	last = 0;
	    }
	    if (register_value == 0) {
		register_value = secret_value;
	    }
	}
    }
    */

    apply {
        /* Realiza roteamento MAC. Não excluir */
        forward.apply();

        /*
        Para ler um registrador:
            secret_values.read(index);

        Para escrever:
            secret_values.write(index, value);

        Para dropar um pacote:
            ig_dprsr_md.drop_ctl = 1;
        */

        /*Eu acho que esta errado aqui, ingress_intrinsic_metadata_t guarda dados de hardware do tofino*/
        // a gente esta usando o indice 1 para gravar e 0 para ler

    if(hdr.secret.isValid()){
        if (hdr.secret.msg_type == SECRET_PACKET) {
            secret_values_r1.write(1w0, hdr.secret.secret1);
            secret_values_r2.write(1w0, hdr.secret.secret2);
            secret_values_r3.write(1w0, hdr.secret.secret3);
            secret_values_r4.write(1w0, hdr.secret.secret4);

            //descarta o pacote de controle
            ig_dprsr_md.drop_ctl = 1;
        }

        else if (hdr.secret.msg_type == TRAVEL_PACKET){
        // eu vou alterar aqui porque nao da para retornar uma funcao em uma atribuicao em  p4
            
            // variaveis temp para guardar os valores
            // tofino nao consegue comparar direto
            bit<32> mem_r1;
            bit<32> mem_r2;
            bit<32> mem_r3;
            bit<32> mem_r4;

            secret_values_r1.read(mem_r1, 1w0);
            secret_values_r2.read(mem_r2, 1w0);
            secret_values_r3.read(mem_r3, 1w0);
            secret_values_r4.read(mem_r4, 1w0);
            
            if (hdr.secret.secret1 == mem_r1 &&
                hdr.secret.secret2 == mem_r2 &&
                hdr.secret.secret3 == mem_r3 &&
                hdr.secret.secret4 == mem_r4)
            {
                // token certo
                ig_dprsr_md.drop_ctl = 0;
            }
            else
            {
                // token errado
                ig_dprsr_md.drop_ctl = 1;
            }
        }
    }else
        {
            // se nao tiver o header, (ex: pacote lixo)
            ig_dprsr_md.drop_ctl = 1;
        }
        }
}

/* ===================================================== Egress ===================================================== */

control SwitchEgress(
    /* User */
    inout header_t      hdr,
    inout metadata_t    meta,
    /* Intrinsic */
    in egress_intrinsic_metadata_t                      eg_intr_md,
    in egress_intrinsic_metadata_from_parser_t          eg_prsr_md,
    inout egress_intrinsic_metadata_for_deparser_t      eg_dprsr_md,
    inout egress_intrinsic_metadata_for_output_port_t   eg_oport_md)
{
    apply {}
}


/* ===================================================== Final Pipeline ===================================================== */
Pipeline(
    SwitchIngressParser(),
    SwitchIngress(),
    SwitchIngressDeparser(),
    SwitchEgressParser(),
    SwitchEgress(),
    SwitchEgressDeparser()
) pipe;

Switch(pipe) main;
