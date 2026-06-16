#ifndef _HEADERS_
    #define _HEADERS_

#include <core.p4>

#if __TARGET_TOFINO__ == 3
#include <t3na.p4>
#elif __TARGET_TOFINO__ == 2
#include <t2na.p4>
#else
#include <tna.p4>
#endif

typedef bit<48> mac_addr_t;
typedef bit<16> ether_type_t;

header ethernet_h {
    mac_addr_t dst_addr;
    mac_addr_t src_addr;
    bit<16> ether_type;
}

header secret_msg_t{
    bit<8> msg_type; // precisamos desse campo para decidir se a mensagem vai gravar o token, ou so carregar dados
    bit<32> secret1;
    bit<32> secret2;
    bit<32> secret3;
    bit<32> secret4;
}


struct header_t {
    ethernet_h ethernet;
    secret_msg_t secret;
}


#endif /* _HEADERS_ */
