import unittest
from fastapi.testclient import TestClient

from backend.main import app


class TestAgriAiBackend(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.client = TestClient(app)

    def test_01_health_check(self):
        response = self.client.get("/api/v1/health")
        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertEqual(data["status"], "ONLINE")
        self.assertIn("mongodb_connected", data)
        self.assertIn("sms_gateway_active", data)
        self.assertIn("active_products", data["statistics"])

    def test_02_real_time_otp_and_pin_auth(self):
        # 1. Request OTP for a new phone
        phone = "9876500112"
        otp_resp = self.client.post("/api/v1/auth/send-otp", json={"phone": phone})
        self.assertEqual(otp_resp.status_code, 200)
        otp_data = otp_resp.json()
        self.assertIn("verification_id", otp_data)
        self.assertIn("sms_sent", otp_data)
        ver_id = otp_data["verification_id"]
        preview_otp = otp_data.get("sandbox_otp_preview")

        # 2. Wrong OTP should be rejected cleanly
        bad_verify = self.client.post(
            "/api/v1/auth/verify-otp",
            json={"verification_id": ver_id, "sms_code": "000000", "role": "farmer"},
        )
        if preview_otp != "000000":
            self.assertEqual(bad_verify.status_code, 400)

        # 3. Valid OTP logs in and persists user in DB
        if preview_otp:
            good_verify = self.client.post(
                "/api/v1/auth/verify-otp",
                json={
                    "verification_id": ver_id,
                    "sms_code": preview_otp,
                    "role": "farmer",
                    "name": "Test Farmer",
                    "location": "Warangal",
                },
            )
            self.assertEqual(good_verify.status_code, 200)
            session = good_verify.json()
            self.assertIn("access_token", session)
            self.assertEqual(session["user"]["name"], "Test Farmer")

            # Verify token endpoint `/api/v1/auth/me`
            me_resp = self.client.get(
                "/api/v1/auth/me",
                headers={"Authorization": f"Bearer {session['access_token']}"},
            )
            self.assertEqual(me_resp.status_code, 200)
            self.assertEqual(me_resp.json()["phone"], "+919876500112")

        # 4. Register new user with custom PIN and test PIN login
        reg_resp = self.client.post(
            "/api/v1/auth/register",
            json={
                "name": "Startup Buyer",
                "phone": "9876500999",
                "location": "Hyderabad",
                "role": "customer",
                "pin": "654321",
            },
        )
        self.assertEqual(reg_resp.status_code, 201)

        wrong_pin = self.client.post(
            "/api/v1/auth/login-pin",
            json={"phone": "9876500999", "pin": "111111", "role": "customer"},
        )
        self.assertEqual(wrong_pin.status_code, 401)

        good_pin = self.client.post(
            "/api/v1/auth/login-pin",
            json={"phone": "9876500999", "pin": "654321", "role": "customer"},
        )
        self.assertEqual(good_pin.status_code, 200)
        self.assertEqual(good_pin.json()["user"]["name"], "Startup Buyer")

    def test_03_marketplace_order_and_delivery_flow(self):
        # 1. Create product
        prod_resp = self.client.post(
            "/api/v1/marketplace/products",
            json={
                "name": "Organic Red Capsicum",
                "category": "Vegetables",
                "price_per_kg": 60.0,
                "mandi_benchmark": 55.0,
                "available_kg": 100.0,
                "farmer_name": "Ramesh Kumar",
                "farmer_location": "Warangal",
                "farmer_phone": "+91 98765 11001",
                "is_organic": True,
            },
        )
        self.assertEqual(prod_resp.status_code, 201)
        prod_id = prod_resp.json()["id"]

        # 2. Place order -> creates order AND dispatch task
        order_resp = self.client.post(
            "/api/v1/orders/create",
            json={
                "product_id": prod_id,
                "quantity_kg": 10.0,
                "buyer_name": "Dr. Priya Sharma",
                "buyer_phone": "+91 98765 99001",
                "delivery_address": "Hanamkonda",
                "payment_method": "RAZORPAY_UPI",
            },
        )
        self.assertEqual(order_resp.status_code, 201)
        order = order_resp.json()
        self.assertEqual(order["total_amount"], 600.0)
        order_id = order["id"]
        delivery_otp = order["delivery_otp"]

        # 3. Verify linked dispatch task exists & run Accept -> Pickup -> Verify OTP
        tasks = self.client.get("/api/v1/delivery/tasks").json()
        linked_task = next((t for t in tasks if t["order_id"] == order_id), None)
        self.assertIsNotNone(linked_task)
        task_id = linked_task["id"]

        self.assertEqual(self.client.post(f"/api/v1/delivery/tasks/{task_id}/accept").status_code, 200)
        self.assertEqual(self.client.post(f"/api/v1/delivery/tasks/{task_id}/pickup").status_code, 200)
        verify_task = self.client.post(
            f"/api/v1/delivery/tasks/{task_id}/verify-otp",
            json={"otp": delivery_otp},
        )
        self.assertEqual(verify_task.status_code, 200)
        self.assertTrue(verify_task.json()["verified"])

    def test_04_reviews_and_crop_doctor_and_voice(self):
        rev_resp = self.client.post(
            "/api/v1/reviews",
            json={
                "farmer_name": "Ramesh Kumar",
                "buyer_name": "Dr. Priya Sharma",
                "rating": 5.0,
                "comment": "Crisp and fresh organic produce.",
                "usability_feedback": "Seamless UPI checkout.",
                "persona_type": "CONSUMER_TEST",
            },
        )
        self.assertEqual(rev_resp.status_code, 201)

        diag_resp = self.client.post(
            "/api/v1/crop-doctor/diagnose",
            json={
                "crop_name": "Tomato",
                "disease_name": "Early Blight",
                "health_score": 68,
                "severity": "Moderate",
                "confidence": 0.93,
                "organic_treatments": ["Neem Oil 5ml/L"],
                "chemical_treatments": ["Mancozeb 2.5g/L"],
                "farmer_id": "user-farmer-ramesh",
            },
        )
        self.assertEqual(diag_resp.status_code, 201)
        history = self.client.get("/api/v1/crop-doctor/history?user_id=user-farmer-ramesh").json()
        self.assertGreater(len(history), 0)

        voice_resp = self.client.post("/api/v1/voice/ask", json={"query": "today mandi cotton price", "language": "en"})
        self.assertEqual(voice_resp.status_code, 200)
        self.assertIn("Cotton", voice_resp.json()["reply"])

    def test_05_mandi_admin_kyc_settings_and_broadcasts(self):
        rates = self.client.get("/api/v1/mandi/rates").json()
        self.assertGreater(len(rates), 0)

        analytics = self.client.get("/api/v1/admin/analytics").json()
        self.assertIn("total_gmv", analytics)

        kyc_list = self.client.get("/api/v1/admin/kyc").json()
        self.assertGreater(len(kyc_list), 0)

        broadcast = self.client.post(
            "/api/v1/admin/broadcasts",
            json={"district": "Warangal District", "crop": "Cotton", "advisory": "Monitor pink bollworm traps."},
        )
        self.assertEqual(broadcast.status_code, 201)

        settings = self.client.put("/api/v1/admin/settings", json={"platform_commission_percent": 4.0}).json()
        self.assertEqual(settings["platform_commission_percent"], 4.0)

    def test_06_simulation_and_community_and_radar_and_calculator(self):
        sim = self.client.post("/api/v1/simulation/run", json={"cycles": 1}).json()
        self.assertEqual(sim["personas_involved"], 4)
        self.assertGreater(sim["transactions_count"], 0)

        analysis = self.client.get("/api/v1/simulation/analysis").json()
        self.assertGreater(len(analysis["feature_recommendations"]), 0)

        posts = self.client.get("/api/v1/community/posts").json()
        self.assertGreater(len(posts), 0)
        post_id = posts[0]["id"]
        orig_upvotes = posts[0]["upvotes"]
        upvoted = self.client.post(f"/api/v1/community/posts/{post_id}/upvote").json()
        self.assertEqual(upvoted["upvotes"], orig_upvotes + 1)

        radar = self.client.get("/api/v1/satellite/farm-radar?lat=17.9689&lng=79.5941").json()
        self.assertGreater(radar["ndvi_index"], 0.7)

        calc = self.client.post(
            "/api/v1/calculator/dilution",
            json={
                "crop_name": "Tomato",
                "disease_name": "Early Blight",
                "acreage": 2.0,
                "tank_capacity_liters": 16.0,
                "treatment_type": "organic",
            },
        ).json()
        self.assertEqual(calc["water_volume_liters"], 400.0)
        self.assertEqual(calc["tanks_count"], 25.0)

    def test_07_serverless_stateless_otp_fallback(self):
        # Issue an OTP for a fresh phone number, simulate missing local DB row (cold container), and verify signed verification_id works
        import random
        from backend.database import db_store

        fresh_phone = f"98765{random.randint(10000, 99999)}"
        otp_resp = self.client.post("/api/v1/auth/send-otp", json={"phone": fresh_phone})
        self.assertEqual(otp_resp.status_code, 200)
        otp_data = otp_resp.json()
        self.assertFalse(otp_data["account_exists"])
        ver_id = otp_data["verification_id"]
        preview_otp = otp_data.get("sandbox_otp_preview")

        if preview_otp:
            # Simulate cross-container call where SQLite /tmp doesn't contain the OTP session
            if not db_store.mongo_connected:
                with db_store._sqlite_conn() as conn:
                    conn.execute("DELETE FROM doc_store WHERE collection = 'otp_sessions' AND doc_id = ?;", (ver_id,))

            verify_resp = self.client.post(
                "/api/v1/auth/verify-otp",
                json={
                    "verification_id": ver_id,
                    "sms_code": preview_otp,
                    "role": "customer",
                    "name": "Cold Container User",
                    "location": "Hyderabad",
                },
            )
            self.assertEqual(verify_resp.status_code, 200)
            self.assertEqual(verify_resp.json()["user"]["name"], "Cold Container User")

    def test_08_farm_help_opportunities_and_applications(self):
        # 1. Discover nearby farms sorted by distance
        nearby = self.client.get("/api/v1/farm-help/opportunities?lat=17.9689&lng=79.5941")
        self.assertEqual(nearby.status_code, 200)
        opps = nearby.json()
        self.assertGreaterEqual(len(opps), 4)
        self.assertLessEqual(opps[0]["distance_km"], opps[-1]["distance_km"])

        # 2. Farmer posts a new farm help listing
        post_resp = self.client.post(
            "/api/v1/farm-help/opportunities",
            json={
                "farmer_id": "user-farmer-ramesh",
                "farmer_name": "Ramesh Kumar",
                "farmer_phone": "+919876543210",
                "farm_name": "Ramesh Greenhouse Plot",
                "location": "Geesugonda, Warangal",
                "latitude": 17.9700,
                "longitude": 79.5950,
                "crop_name": "Organic Capsicum",
                "title": "Greenhouse Drip Check & Harvesting",
                "description": "Looking for someone eager to learn protected greenhouse farming.",
                "task_category": "Harvesting",
                "compensation_type": "Volunteer & Learn",
                "compensation_label": "Farm Meals + Certificate",
                "spots_total": 2,
            },
        )
        self.assertEqual(post_resp.status_code, 201)
        new_opp = post_resp.json()
        opp_id = new_opp["id"]

        # 3. Helper applies ("I Want to Help")
        apply_resp = self.client.post(
            f"/api/v1/farm-help/opportunities/{opp_id}/apply",
            json={
                "helper_id": "helper-arjun",
                "helper_name": "Arjun Verma",
                "helper_phone": "+919876501234",
                "helper_location": "Hanamkonda",
                "help_mode": "Volunteer & Learn",
                "availability": "This Weekend",
                "experience_level": "Beginner (Eager to Learn)",
                "message": "Namaste! I want to do farming and help on your farm.",
            },
        )
        self.assertEqual(apply_resp.status_code, 201)
        req_id = apply_resp.json()["id"]
        self.assertEqual(apply_resp.json()["status"], "pending")

        # 4. Farmer accepts the helper request and filled count increments
        acc_resp = self.client.patch(
            f"/api/v1/farm-help/requests/{req_id}/status",
            json={"status": "accepted", "farmer_note": "See you at 6:30 AM!"},
        )
        self.assertEqual(acc_resp.status_code, 200)
        self.assertEqual(acc_resp.json()["status"], "accepted")

        # Confirm spots_filled incremented on the listing
        refreshed = self.client.get("/api/v1/farm-help/opportunities").json()
        matched = next(o for o in refreshed if o["id"] == opp_id)
        self.assertEqual(matched["spots_filled"], 1)

    def test_09_farmer_review_core_features(self):
        # 1. Mandi Live Compare
        cmp_resp = self.client.get("/api/v1/mandi/compare?crop=Cotton")
        self.assertEqual(cmp_resp.status_code, 200)
        self.assertGreaterEqual(len(cmp_resp.json()), 3)

        # 2. AgriShield Seed & Pesticide Batch Verification + Fake Report
        genuine = self.client.get("/api/v1/inputs/verify-batch?batch_code=SEED-BPT-2026A")
        self.assertEqual(genuine.status_code, 200)
        self.assertEqual(genuine.json()["status"], "GENUINE")

        fake = self.client.get("/api/v1/inputs/verify-batch?batch_code=COT-BG2-FAKE77")
        self.assertEqual(fake.status_code, 200)
        self.assertEqual(fake.json()["status"], "BLACKLISTED")

        # 3. Soil Health & NPK Fertilizer Planner
        soil = self.client.post(
            "/api/v1/soil/recommend",
            json={
                "farmer_id": "user-farmer-ramesh",
                "crop_name": "Tomato",
                "acreage": 2.0,
                "nitrogen_kg_ha": 180.0,
                "phosphorus_kg_ha": 15.0,
                "potassium_kg_ha": 120.0,
                "ph": 5.8,
            },
        )
        self.assertEqual(soil.status_code, 200)
        self.assertGreater(soil.json()["dap_kg"], 0)
        self.assertIn("Acidic", soil.json()["ph_advisory"])

        # 4. Krishi Yantra Machinery & Cold Storage Booking
        yantra_list = self.client.get("/api/v1/yantra/listings?lat=17.9689&lng=79.5941").json()
        self.assertGreaterEqual(len(yantra_list), 4)
        book_resp = self.client.post(
            f"/api/v1/yantra/listings/{yantra_list[0]['id']}/book",
            json={
                "farmer_id": "user-farmer-ramesh",
                "farmer_name": "Ramesh Kumar",
                "farmer_phone": "+919876543210",
                "booking_date": "2026-12-08",
                "units_count": 3,
            },
        )
        self.assertEqual(book_resp.status_code, 201)
        self.assertEqual(book_resp.json()["status"], "confirmed")

        # 5. Digital Khata Ledger + Govt Schemes Tracker
        add_khata = self.client.post(
            "/api/v1/khata/entries",
            json={
                "farmer_id": "user-farmer-ramesh",
                "crop_name": "Organic Tomato",
                "entry_type": "expense",
                "category": "Fertilizer",
                "title": "Vermicompost 500kg",
                "amount_inr": 1500.0,
            },
        )
        self.assertEqual(add_khata.status_code, 201)
        ledger = self.client.get("/api/v1/khata/entries?farmer_id=user-farmer-ramesh").json()
        self.assertGreater(len(ledger["entries"]), 0)

        schemes = self.client.get("/api/v1/schemes").json()
        self.assertGreaterEqual(len(schemes), 4)
        track = self.client.post(
            f"/api/v1/schemes/{schemes[0]['id']}/track",
            json={"farmer_id": "user-farmer-ramesh", "farmer_name": "Ramesh Kumar", "land_acres": 3.5},
        )
        self.assertEqual(track.status_code, 201)


if __name__ == "__main__":
    unittest.main()
