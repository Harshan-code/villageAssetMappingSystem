-- Village Asset Map — demo seed data
-- Aligned with lib/data/demo_data.dart (28 assets, 28 inventory items,
-- 16 grievances, 8 audit logs). Safe to re-run: uses ON CONFLICT on primary keys.

begin;

-- Assets
insert into public.assets (id, name, category, condition, latitude, longitude, ward_number, population_served, created_at) values
('11111111-1111-4111-8111-000000000001', 'Ward 1 Borewell & Overhead Tank', 'Water', 'Operational', 12.2961, 76.6402, 1, 1450, now() - interval '420 days'),
('11111111-1111-4111-8111-000000000002', 'Ward 3 Drinking Water Kiosk', 'Water', 'Needs Repair', 12.2989, 76.6361, 3, 860, now() - interval '360 days'),
('11111111-1111-4111-8111-000000000003', 'Main Water Pipeline Junction', 'Water', 'Critical Failure', 12.2924, 76.6437, 5, 2200, now() - interval '640 days'),
('11111111-1111-4111-8111-000000000004', 'Ward 7 Community Well', 'Water', 'Operational', 12.3012, 76.6479, 7, 640, now() - interval '720 days'),
('11111111-1111-4111-8111-000000000005', 'Ward 6 Overhead Service Tank', 'Water', 'Needs Repair', 12.2891, 76.6387, 6, 1700, now() - interval '510 days'),
('11111111-1111-4111-8111-000000000006', 'Ward 2 Distribution Transformer', 'Power', 'Critical Failure', 12.3001, 76.6322, 2, 3100, now() - interval '880 days'),
('11111111-1111-4111-8111-000000000007', 'Ward 4 Street Light Circuit', 'Power', 'Needs Repair', 12.2942, 76.6481, 4, 980, now() - interval '300 days'),
('11111111-1111-4111-8111-000000000008', 'Ward 6 11kV Feeder Pillar', 'Power', 'Operational', 12.2887, 76.6411, 6, 1750, now() - interval '760 days'),
('11111111-1111-4111-8111-000000000009', 'Ward 8 Distribution Transformer', 'Power', 'Operational', 12.2908, 76.6508, 8, 1240, now() - interval '590 days'),
('11111111-1111-4111-8111-000000000010', 'Main Bazaar Road', 'Roads', 'Needs Repair', 12.2968, 76.6385, 1, 2600, now() - interval '980 days'),
('11111111-1111-4111-8111-000000000011', 'School Access Road', 'Roads', 'Critical Failure', 12.2995, 76.6348, 3, 1200, now() - interval '860 days'),
('11111111-1111-4111-8111-000000000012', 'Canal Bund Road', 'Roads', 'Operational', 12.2902, 76.6512, 8, 780, now() - interval '450 days'),
('11111111-1111-4111-8111-000000000013', 'Bus Stand Approach Road', 'Roads', 'Operational', 12.2979, 76.6305, 2, 950, now() - interval '380 days'),
('11111111-1111-4111-8111-000000000014', 'Ward 2 Community Toilet Block', 'Sanitation', 'Needs Repair', 12.2987, 76.6331, 2, 1100, now() - interval '670 days'),
('11111111-1111-4111-8111-000000000015', 'Ward 5 Stormwater Drain', 'Sanitation', 'Critical Failure', 12.2931, 76.6429, 5, 1900, now() - interval '740 days'),
('11111111-1111-4111-8111-000000000016', 'Solid Waste Segregation Shed', 'Sanitation', 'Operational', 12.2893, 76.6398, 6, 1500, now() - interval '410 days'),
('11111111-1111-4111-8111-000000000017', 'Ward 4 Community Soak Pit', 'Sanitation', 'Operational', 12.2936, 76.6472, 4, 620, now() - interval '290 days'),
('11111111-1111-4111-8111-000000000018', 'Solar Street Light Cluster', 'Solar', 'Operational', 12.2955, 76.6374, 1, 900, now() - interval '240 days'),
('11111111-1111-4111-8111-000000000019', 'Ward 4 Solar Water Pump', 'Solar', 'Needs Repair', 12.2949, 76.6462, 4, 700, now() - interval '330 days'),
('11111111-1111-4111-8111-000000000020', 'Ward 7 Solar Microgrid', 'Solar', 'Critical Failure', 12.3021, 76.6468, 7, 450, now() - interval '200 days'),
('11111111-1111-4111-8111-000000000021', 'Government Primary School', 'Schools', 'Operational', 12.2972, 76.6410, 1, 640, now() - interval '1200 days'),
('11111111-1111-4111-8111-000000000022', 'Government High School', 'Schools', 'Needs Repair', 12.3006, 76.6366, 3, 820, now() - interval '1050 days'),
('11111111-1111-4111-8111-000000000023', 'Ward 8 Anganwadi Learning Centre', 'Schools', 'Operational', 12.2898, 76.6497, 8, 310, now() - interval '520 days'),
('11111111-1111-4111-8111-000000000024', 'Ward 5 Digital Classroom', 'Schools', 'Operational', 12.2927, 76.6445, 5, 510, now() - interval '160 days'),
('11111111-1111-4111-8111-000000000025', 'Ward 2 Stormwater Culvert', 'Bridges', 'Critical Failure', 12.2993, 76.6310, 2, 1300, now() - interval '910 days'),
('11111111-1111-4111-8111-000000000026', 'Ward 5 Village Footbridge', 'Bridges', 'Needs Repair', 12.2920, 76.6452, 5, 600, now() - interval '830 days'),
('11111111-1111-4111-8111-000000000027', 'Canal Crossing Bridge', 'Bridges', 'Operational', 12.3028, 76.6485, 7, 850, now() - interval '690 days'),
('11111111-1111-4111-8111-000000000028', 'Ward 6 Minor Bridge', 'Bridges', 'Operational', 12.2880, 76.6432, 6, 720, now() - interval '600 days')
on conflict (id) do update set
  name = excluded.name,
  category = excluded.category,
  condition = excluded.condition,
  latitude = excluded.latitude,
  longitude = excluded.longitude,
  ward_number = excluded.ward_number,
  population_served = excluded.population_served,
  created_at = excluded.created_at;

-- Inventory (official price registry)
insert into public.inventory_prices (id, material_name, category, unit_metric, unit_cost_inr, stock_quantity) values
('22222222-2222-4222-8222-000000000001', 'PVC Pipe 110mm', 'Water', 'meters', 420, 2400),
('22222222-2222-4222-8222-000000000002', 'HDPE Pipe 63mm', 'Water', 'meters', 185, 1800),
('22222222-2222-4222-8222-000000000003', 'Submersible Pump 1.5HP', 'Water', 'pieces', 18500, 12),
('22222222-2222-4222-8222-000000000004', 'Ball Valve 2 inch', 'Water', 'pieces', 950, 48),
('22222222-2222-4222-8222-000000000005', 'Overhead Tank 2000L', 'Water', 'pieces', 26500, 6),
('22222222-2222-4222-8222-000000000006', 'Copper Cable 4mm', 'Power', 'meters', 78, 5000),
('22222222-2222-4222-8222-000000000007', 'Distribution Transformer 100kVA', 'Power', 'pieces', 285000, 3),
('22222222-2222-4222-8222-000000000008', 'LED Street Light 60W', 'Power', 'pieces', 3200, 120),
('22222222-2222-4222-8222-000000000009', 'GI Earthing Kit', 'Power', 'pieces', 2600, 24),
('22222222-2222-4222-8222-000000000010', 'MCB 63A', 'Power', 'pieces', 1250, 64),
('22222222-2222-4222-8222-000000000011', 'Bitumen Mix VG-30', 'Roads', 'bags', 1250, 380),
('22222222-2222-4222-8222-000000000012', 'Cement OPC 53 Grade', 'Roads', 'bags', 410, 900),
('22222222-2222-4222-8222-000000000013', 'Paver Block 60mm', 'Roads', 'pieces', 48, 8500),
('22222222-2222-4222-8222-000000000014', 'M-Sand', 'Roads', 'bags', 55, 1200),
('22222222-2222-4222-8222-000000000015', 'RCC Pipe 300mm', 'Sanitation', 'meters', 1150, 640),
('22222222-2222-4222-8222-000000000016', 'Manhole Cover', 'Sanitation', 'pieces', 2800, 75),
('22222222-2222-4222-8222-000000000017', 'Chlorine Tablets', 'Sanitation', 'pieces', 12, 4000),
('22222222-2222-4222-8222-000000000018', 'Septic Tank Bio-Culture', 'Sanitation', 'liters', 540, 140),
('22222222-2222-4222-8222-000000000019', 'Solar Panel 335W', 'Solar', 'pieces', 9800, 45),
('22222222-2222-4222-8222-000000000020', 'Solar Inverter 5kW', 'Solar', 'pieces', 42000, 8),
('22222222-2222-4222-8222-000000000021', 'Solar Battery 150Ah', 'Solar', 'pieces', 14500, 22),
('22222222-2222-4222-8222-000000000022', 'Solar Charge Controller', 'Solar', 'pieces', 6800, 15),
('22222222-2222-4222-8222-000000000023', 'Classroom Desk', 'Schools', 'pieces', 2400, 160),
('22222222-2222-4222-8222-000000000024', 'Roofing Sheet', 'Schools', 'pieces', 860, 300),
('22222222-2222-4222-8222-000000000025', 'Waterproof Paint', 'Schools', 'liters', 320, 480),
('22222222-2222-4222-8222-000000000026', 'Steel Rebar 12mm', 'Bridges', 'pieces', 680, 620),
('22222222-2222-4222-8222-000000000027', 'Bridge Bearing Pad', 'Bridges', 'pieces', 5600, 18),
('22222222-2222-4222-8222-000000000028', 'RCC Grout', 'Bridges', 'bags', 720, 240)
on conflict (id) do update set
  material_name = excluded.material_name,
  category = excluded.category,
  unit_metric = excluded.unit_metric,
  unit_cost_inr = excluded.unit_cost_inr,
  stock_quantity = excluded.stock_quantity;

-- Grievances
insert into public.grievances (id, asset_id, citizen_name, contact_number, description, photo_url, status, urgency_score, created_at) values
('33333333-3333-4333-8333-000000000001', '11111111-1111-4111-8111-000000000003', 'Lakshmi Devi', '+91 98450 11221', 'ಮುಖ್ಯ ಕುಡಿಯುವ ನೀರಿನ ಪೈಪ್ ಲೈನ್ ಅಂಗನವಾಡಿ ಹತ್ತಿರ ಒಡೆದು ನೀರು ಹರಿಯುತ್ತಿದೆ. ಮಕ್ಕಳಿಗೆ ಕುಡಿಯುವ ನೀರು ಸಿಗುತ್ತಿಲ್ಲ.', 'https://picsum.photos/seed/village-water-pipe/900/620', 'Pending', 9, now() - interval '22 hours'),
('33333333-3333-4333-8333-000000000002', '11111111-1111-4111-8111-000000000006', 'Ramesh Gowda', '+91 98860 44551', 'Transformer near the bus stand is sparking and making loud noise. Power has been out since last night, urgent!', 'https://picsum.photos/seed/village-transformer/900/620', 'Pending', 10, now() - interval '5 hours'),
('33333333-3333-4333-8333-000000000003', '11111111-1111-4111-8111-000000000015', 'Savitha M', '+91 97400 88312', 'Stormwater drain is overflowing near the temple street. Dirty water entering two houses and mosquito breeding started.', 'https://picsum.photos/seed/village-drain/900/620', 'In Progress', 8, now() - interval '50 hours'),
('33333333-3333-4333-8333-000000000004', '11111111-1111-4111-8111-000000000011', 'Manjunath S', '+91 99001 77234', 'School access road has deep potholes. Children are falling while walking to school. This is dangerous during rain.', 'https://picsum.photos/seed/village-road/900/620', 'Pending', 7, now() - interval '128 hours'),
('33333333-3333-4333-8333-000000000005', '11111111-1111-4111-8111-000000000014', 'Fatima Begum', '+91 88670 22109', 'Community toilet block has no water supply and the doors are broken. Women are facing difficulty in the evening.', 'https://picsum.photos/seed/village-toilet/900/620', 'In Progress', 5, now() - interval '75 hours'),
('33333333-3333-4333-8333-000000000006', '11111111-1111-4111-8111-000000000022', 'Krishnappa', '+91 94480 55671', 'Government high school roof is leaking in the science classroom. Rainwater is falling on the students and wiring.', 'https://picsum.photos/seed/village-school/900/620', 'Pending', 7, now() - interval '150 hours'),
('33333333-3333-4333-8333-000000000007', '11111111-1111-4111-8111-000000000026', 'Anitha R', '+91 97310 66240', 'Footbridge railing is broken on the canal side. Children cross here to reach the fields; someone could fall.', 'https://picsum.photos/seed/village-bridge/900/620', 'In Progress', 8, now() - interval '100 hours'),
('33333333-3333-4333-8333-000000000008', '11111111-1111-4111-8111-000000000002', 'Basavaraj', '+91 98800 34512', 'Drinking water kiosk has very low pressure in the mornings. Ward 3 residents are waiting for more than an hour.', 'https://picsum.photos/seed/village-kiosk/900/620', 'Resolved', 4, now() - interval '216 hours'),
('33333333-3333-4333-8333-000000000009', '11111111-1111-4111-8111-000000000007', 'Shobha', '+91 90080 77812', 'Three street lights on the 4th ward main road are not working. It is dark after 7 pm and unsafe for women.', 'https://picsum.photos/seed/village-streetlight/900/620', 'Resolved', 5, now() - interval '288 hours'),
('33333333-3333-4333-8333-000000000010', '11111111-1111-4111-8111-000000000025', 'Irfan Khan', '+91 97420 90981', 'Culvert is blocked with silt and plastic waste. The road floods even after a short rain and two-wheelers are skidding.', 'https://picsum.photos/seed/village-culvert/900/620', 'Pending', 7, now() - interval '30 hours'),
('33333333-3333-4333-8333-000000000011', '11111111-1111-4111-8111-000000000019', 'Deepa', '+91 88840 12390', 'Solar water pump stopped working two days ago. The borewell for the horticulture plots has no water now.', 'https://picsum.photos/seed/village-solarpump/900/620', 'In Progress', 6, now() - interval '58 hours'),
('33333333-3333-4333-8333-000000000012', '11111111-1111-4111-8111-000000000010', 'Shivanna', '+91 99020 44108', 'Bazaar road surface has broken near the vegetable market. Dust is entering the shops and the drain is choked.', 'https://picsum.photos/seed/village-bazaar/900/620', 'Resolved', 4, now() - interval '360 hours'),
('33333333-3333-4333-8333-000000000013', '11111111-1111-4111-8111-000000000020', 'Nagamma', '+91 94490 66712', 'ಸೋಲಾರ್ ಮೈಕ್ರೋಗ್ರಿಡ್ ಬ್ಯಾಟರಿ ಕೆಟ್ಟುಹೋಗಿದೆ. ಸಂಜೆ 6 ಗಂಟೆಯ ನಂತರ ವಾರ್ಡ್ 7 ರಲ್ಲಿ ವಿದ್ಯುತ್ ಇಲ್ಲ. ತುರ್ತು ದುರಸ್ತಿ ಬೇಕು.', 'https://picsum.photos/seed/village-microgrid/900/620', 'Pending', 9, now() - interval '68 hours'),
('33333333-3333-4333-8333-000000000014', '11111111-1111-4111-8111-000000000013', 'Prakash', '+91 90190 88234', 'Bus stand approach road gets flooded because the side drain is blocked. Buses are stopping on the highway.', 'https://picsum.photos/seed/village-busstand/900/620', 'Resolved', 5, now() - interval '198 hours'),
('33333333-3333-4333-8333-000000000015', '11111111-1111-4111-8111-000000000017', 'Sujatha', '+91 97390 33445', 'Bad smell from the community soak pit near the anganwadi. Children are complaining of nausea in the afternoon.', 'https://picsum.photos/seed/village-soakpit/900/620', 'Resolved', 4, now() - interval '270 hours'),
('33333333-3333-4333-8333-000000000016', '11111111-1111-4111-8111-000000000023', 'Vinod Kumar', '+91 88610 55778', 'Anganwadi roof sheet is loose and making noise. During wind, rainwater enters the learning corner.', 'https://picsum.photos/seed/village-anganwadi/900/620', 'Resolved', 5, now() - interval '160 hours')
on conflict (id) do update set
  asset_id = excluded.asset_id,
  citizen_name = excluded.citizen_name,
  contact_number = excluded.contact_number,
  description = excluded.description,
  photo_url = excluded.photo_url,
  status = excluded.status,
  urgency_score = excluded.urgency_score,
  created_at = excluded.created_at;

-- Audit logs (admin_id uses DemoData.adminId)
insert into public.audit_logs (id, admin_id, action_type, timestamp) values
('44444444-4444-4444-8444-000000000001', '99999999-9999-4999-8999-000000000001', 'Admin session started · Command Center', now() - interval '12 minutes'),
('44444444-4444-4444-8444-000000000002', '99999999-9999-4999-8999-000000000001', 'Viewed repair estimate for Ward 5', now() - interval '28 minutes'),
('44444444-4444-4444-8444-000000000003', '99999999-9999-4999-8999-000000000001', 'Grievance GRV-000003 moved to In Progress', now() - interval '2 hours'),
('44444444-4444-4444-8444-000000000004', '99999999-9999-4999-8999-000000000001', 'Bulk inventory import · 6 rows merged', now() - interval '5 hours'),
('44444444-4444-4444-8444-000000000005', '99999999-9999-4999-8999-000000000001', 'Map layer changed to Satellite', now() - interval '9 hours'),
('44444444-4444-4444-8444-000000000006', '99999999-9999-4999-8999-000000000001', 'Asset updated · Ward 2 Distribution Transformer', now() - interval '1 day 3 hours'),
('44444444-4444-4444-8444-000000000007', '99999999-9999-4999-8999-000000000001', 'Grievance GRV-000008 marked Resolved', now() - interval '1 day 8 hours'),
('44444444-4444-4444-8444-000000000008', '99999999-9999-4999-8999-000000000001', 'Exported official price registry as CSV', now() - interval '2 days')
on conflict (id) do update set
  admin_id = excluded.admin_id,
  action_type = excluded.action_type,
  timestamp = excluded.timestamp;

commit;
