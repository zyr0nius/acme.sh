#!/usr/bin/env sh

dns_regfish_info='regfish.de
Site: regfish.de
Docs: github.com/acmesh-official/acme.sh/wiki/dnsapi2#dns_regfish
Options:
    REGFISH_Key API Key
'

REGFISH_Api="https://api.regfish.com"  

########  Public functions #####################

# Usage: dns_regfish_add _acme-challenge.www.example.com "txtvalue"

dns_regfish_add() {
    fulldomain=$1
    txtvalue=$2

    REGFISH_Key="${REGFISH_Key:-$(_readaccountconf_mutable REGFISH_Key)}"

    if [ -z "$REGFISH_Key" ]; then

        REGFISH_Key=""
        _err "You didn't specify the regfish API key (REGFISH_Key)."
        _err "Create a key in the regfish dashboard and try again."

        return 1

    fi

    _saveaccountconf_mutable REGFISH_Key "$REGFISH_Key"
    _info "Adding TXT record for $fulldomain"

    # regfish detects the zone automatically; name must be an FQDN ending with a dot
    body="{\"type\":\"TXT\",\"name\":\"${fulldomain}.\",\"data\":\"${txtvalue}\",\"ttl\":120}"

    if ! _regfish_rest POST "/dns/rr" "$body"; then
        _err "Failed to add TXT record."
        return 1
    fi


    rrid=$(echo "$response" | _egrep_o '"id": *[0-9]+' | head -n 1 | cut -d : -f 2 | tr -d ' ')

    if [ -z "$rrid" ]; then
        _err "Could not determine record id from response: $response"
        return 1
    fi

    _debug rrid "$rrid"
    _savedomainconf "REGFISH_RRID_$(echo "$fulldomain" | tr '.-' '__')" "$rrid"
    _info "TXT record added (id $rrid)"
    return 0
}

dns_regfish_rm() {
    true;
}
 

####################  Private functions below ##################################
  

# Do we need _get_root() ?
#_get_root() {
# domain=$1
#}
 

_regfish_rest() {
    m=$1
    ep=$2
    data=$3

    export _H1="x-api-key: $REGFISH_Key"
    export _H2="Accept: application/json"

    if [ "$m" = "GET" ]; then
        response="$(_get "REGFISH_Api$ep")"
    else
        response="$(_post "$data" "$REGFISH_Api$ep" "" "$m" "application/json")"
    fi

    if [ "$?" != "0" ]; then
        _err "Request to $ep failed."
        return 1
    fi

    _debug2 response "$response"


    if echo "$response" | _egrep_o '"success": *false' >/dev/null; then
        _err "regfish API error: $response"
        return 1
    fi
    
    return 0
}