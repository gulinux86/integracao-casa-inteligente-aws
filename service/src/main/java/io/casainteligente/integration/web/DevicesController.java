package io.casainteligente.integration.web;

import io.casainteligente.integration.partner.PartnerClient;
import io.casainteligente.integration.partner.UpstreamResponse;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class DevicesController {

    private final PartnerClient partner;

    public DevicesController(PartnerClient partner) {
        this.partner = partner;
    }

    /** Returns the partner JSON unchanged: no field is modelled (contract not confirmed). */
    @GetMapping("/dispositivos")
    public ResponseEntity<byte[]> devices() {
        UpstreamResponse response = partner.listDevices();
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_TYPE, response.contentType())
                .header(HttpHeaders.CACHE_CONTROL, "no-store")
                .body(response.body());
    }
}
