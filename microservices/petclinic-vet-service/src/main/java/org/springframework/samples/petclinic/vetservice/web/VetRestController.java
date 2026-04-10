package org.springframework.samples.petclinic.vetservice.web;

import org.springframework.cache.annotation.Cacheable;
import org.springframework.http.MediaType;
import org.springframework.samples.petclinic.vetservice.model.Vet;
import org.springframework.samples.petclinic.vetservice.model.Vets;
import org.springframework.samples.petclinic.vetservice.repository.VetRepository;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Collection;

@RestController
public class VetRestController {

    private final VetRepository vetRepository;

    public VetRestController(VetRepository vetRepository) {
        this.vetRepository = vetRepository;
    }

    @GetMapping(value = "/vets", produces = MediaType.APPLICATION_JSON_VALUE)
    @Cacheable("vets")
    public Collection<Vet> showVets() {
        return vetRepository.findAll();
    }

    @GetMapping(value = "/vets.json", produces = MediaType.APPLICATION_JSON_VALUE)
    @Cacheable("vets")
    public Vets showVetsJson() {
        return buildVets();
    }

    @GetMapping(value = "/vets.xml", produces = MediaType.APPLICATION_XML_VALUE)
    public Vets showVetsXml() {
        return buildVets();
    }

    private Vets buildVets() {
        Vets vets = new Vets();
        vets.getVetList().addAll(vetRepository.findAll());
        return vets;
    }
}
