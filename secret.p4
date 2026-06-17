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

    const bit<8> TRAVEL_PACKET = 0;
    const bit<8> SECRET_PACKET = 1;

    apply {
        /* Realiza roteamento MAC. Não excluir */
        forward.apply();

    if(hdr.secret.isValid()){
        if (hdr.secret.msg_type == SECRET_PACKET) {
            secret_values_r1.write(1w0, hdr.secret.token.secret1);
            secret_values_r2.write(1w0, hdr.secret.token.secret2);
            secret_values_r3.write(1w0, hdr.secret.token.secret3);
            secret_values_r4.write(1w0, hdr.secret.token.secret4);

            //descarta o pacote de controle
            ig_dprsr_md.drop_ctl = 1;
        }

        else if (hdr.secret.msg_type == TRAVEL_PACKET){
            
            bit<32> mem_r1 = secret_values_r1.read(1w0);
            bit<32> mem_r2 = secret_values_r2.read(1w0);
            bit<32> mem_r3 = secret_values_r3.read(1w0);
            bit<32> mem_r4 = secret_values_r4.read(1w0);
            
            if (hdr.secret.token.secret1 == mem_r1)
            {
                if (hdr.secret.token.secret2 == mem_r2)
		{
	            if (hdr.secret.token.secret3 == mem_r3)
		    {
	                if (hdr.secret.token.secret4 == mem_r4)
			{
	                    // token certo
            		    ig_dprsr_md.drop_ctl = 0;
			} 
			else
			{
			    ig_dprsr_md.drop_ctl = 1;
			}
		    } 
		    else
		    {
	       	        ig_dprsr_md.drop_ctl = 1;
		    }
		} 
		else
		{
		    ig_dprsr_md.drop_ctl = 1;
		}
            }
            else
            {
                // token errado
                ig_dprsr_md.drop_ctl = 1;
            }
        }
        else
        {
            // se nao tiver o header, (ex: pacote lixo)
            ig_dprsr_md.drop_ctl = 1;
    	}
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