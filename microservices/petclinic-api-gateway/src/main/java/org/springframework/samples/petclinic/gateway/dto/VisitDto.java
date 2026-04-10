package org.springframework.samples.petclinic.gateway.dto;

import com.fasterxml.jackson.annotation.JsonFormat;

import java.time.LocalDate;

public class VisitDto {

    private Integer id;
    private Integer petId;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate date;

    private String description;

    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }

    public Integer getPetId() { return petId; }
    public void setPetId(Integer petId) { this.petId = petId; }

    public LocalDate getDate() { return date; }
    public void setDate(LocalDate date) { this.date = date; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
}
