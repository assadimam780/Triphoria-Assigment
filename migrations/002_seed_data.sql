-- Seed data: 100+ hotel bookings across multiple cities, orgs, and statuses

DO $$
DECLARE
    cities TEXT[] := ARRAY['delhi', 'mumbai', 'bangalore', 'chennai', 'hyderabad', 'pune', 'kolkata'];
    statuses TEXT[] := ARRAY['confirmed', 'pending', 'cancelled', 'completed', 'no_show'];
    org_ids UUID[] := ARRAY[
        '11111111-1111-1111-1111-111111111111'::UUID,
        '22222222-2222-2222-2222-222222222222'::UUID,
        '33333333-3333-3333-3333-333333333333'::UUID,
        '44444444-4444-4444-4444-444444444444'::UUID,
        '55555555-5555-5555-5555-555555555555'::UUID
    ];
    booking_id UUID;
    i INT;
    j INT;
    selected_city TEXT;
    selected_status TEXT;
    selected_org UUID;
    checkin DATE;
    checkout DATE;
    amount NUMERIC(12,2);
    event_types TEXT[] := ARRAY['created', 'confirmed', 'payment_received', 'checked_in', 'checked_out', 'cancelled'];
BEGIN
    FOR i IN 1..120 LOOP
        selected_city := cities[1 + (i % array_length(cities, 1))];
        selected_status := statuses[1 + (i % array_length(statuses, 1))];
        selected_org := org_ids[1 + (i % array_length(org_ids, 1))];
        checkin := CURRENT_DATE + ((i % 30) - 15);
        checkout := checkin + (1 + (i % 5));
        amount := ROUND((1500 + (i * 37.5))::NUMERIC, 2);

        INSERT INTO hotel_bookings (
            org_id, hotel_id, city, checkin_date, checkout_date, amount, status, created_at
        ) VALUES (
            selected_org,
            'HOTEL-' || LPAD(i::TEXT, 4, '0'),
            selected_city,
            checkin,
            checkout,
            amount,
            selected_status,
            NOW() - ((i % 45) || ' days')::INTERVAL - ((i % 24) || ' hours')::INTERVAL
        ) RETURNING id INTO booking_id;

        -- Add 1-3 events for roughly half the bookings
        IF i % 2 = 0 THEN
            FOR j IN 1..(1 + (i % 3)) LOOP
                INSERT INTO booking_events (booking_id, event_type, payload, created_at)
                VALUES (
                    booking_id,
                    event_types[1 + ((i + j) % array_length(event_types, 1))],
                    jsonb_build_object(
                        'source', 'seed_script',
                        'sequence', j,
                        'note', 'Automated seed event'
                    ),
                    NOW() - ((i % 45) || ' days')::INTERVAL + (j || ' hours')::INTERVAL
                );
            END LOOP;
        END IF;
    END LOOP;
END $$;
