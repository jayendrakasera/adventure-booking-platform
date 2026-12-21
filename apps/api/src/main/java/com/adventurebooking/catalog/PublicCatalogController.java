package com.adventurebooking.catalog;

import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/v1")
public class PublicCatalogController {
    private final JdbcTemplate jdbc;

    public PublicCatalogController(JdbcTemplate jdbc) { this.jdbc = jdbc; }

    @GetMapping("/categories")
    public List<Map<String, Object>> categories() {
        return jdbc.queryForList("""
            SELECT id, name, slug, description, display_order AS "displayOrder"
            FROM service_categories WHERE is_active = true ORDER BY display_order, name
            """);
    }

    @GetMapping("/services")
    public List<Map<String, Object>> services(@RequestParam(required = false) String category) {
        return jdbc.queryForList("""
            SELECT s.id, s.name, s.slug, s.description, s.booking_type AS "bookingType",
                   s.pricing_model AS "pricingModel", s.confirmation_mode AS "confirmationMode",
                   s.default_duration_minutes AS "durationMinutes", s.base_price AS "basePrice",
                   s.advance_percent AS "advancePercent", s.tax_percent AS "taxPercent",
                   c.name AS "categoryName", c.slug AS "categorySlug"
            FROM services s LEFT JOIN service_categories c ON c.id = s.category_id
            WHERE s.is_active = true AND (? IS NULL OR c.slug = ?)
            ORDER BY c.display_order, s.name
            """, category, category);
    }

    @GetMapping("/services/{slug}")
    public Map<String, Object> service(@PathVariable String slug) {
        List<Map<String, Object>> results = jdbc.queryForList("""
            SELECT s.id, s.name, s.slug, s.description, s.booking_type AS "bookingType",
                   s.pricing_model AS "pricingModel", s.confirmation_mode AS "confirmationMode",
                   s.default_duration_minutes AS "durationMinutes", s.slot_interval_minutes AS "slotIntervalMinutes",
                   s.base_price AS "basePrice", s.advance_percent AS "advancePercent", s.tax_percent AS "taxPercent",
                   c.name AS "categoryName", c.slug AS "categorySlug"
            FROM services s LEFT JOIN service_categories c ON c.id = s.category_id
            WHERE s.slug = ? AND s.is_active = true
            """, slug);
        if (results.isEmpty()) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Service not found");
        return results.get(0);
    }
}
