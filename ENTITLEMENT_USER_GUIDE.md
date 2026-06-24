# Travel Entitlement Engine — Quick Reference

## What It Does

When adding a TP Expense, the system now:
1. Shows Metro/Non-Metro city selection
2. Lets you pick a specific city
3. Takes your distance (KM) traveled
4. **Automatically calculates travel entitlements** based on:
   - Your job designation
   - Distance amount
   - City type (metro vs non-metro)
5. **Displays an EntitlementCard** showing:
   - Travel zone (HQ, EX HQ, or OUTSTATION)
   - Daily allowance
   - Fuel rates (if applicable)
   - Lodging limits (if applicable)
   - Boarding & conveyance limits
   - Flat rate options
   - Rules and guidelines

## How to Use

### Step-by-step:

1. **Open "Add TP Expense" form**
2. **Select City Type:**
   - Click "Metro City" for major metro areas
   - Click "Non-Metro City" for tier 2/3 cities
3. **Select City:**
   - Choose your destination city from the dropdown
4. **Enter Distance:**
   - Scroll to "Distance Traveled (KM)"
   - Enter your one-way distance in KM
5. **View Entitlements:**
   - The **EntitlementCard will automatically appear** between city selection and KM input
   - Shows all applicable allowances and rules
6. **Fill rest of form** and submit

---

## Entitlements Explained

### HQ Zone (0–50 KM)

**Zone Badge:** Blue - "HQ"

**Allowances:**
- Daily Allowance: ₹400–600 (based on your designation)

**Rules:**
- No overnight stay allowed
- PGB entry is mandatory
- Same-day return expected
- Submit within 48 hours

**Best for:** Day trips within/near headquarters city

---

### EX HQ Zone (51–150 KM)

**Zone Badge:** Orange - "EX HQ"

**Allowances:**
- Daily Allowance: ₹350–550
- Fuel: ₹6 per KM

**Rules:**
- Same-day return strongly preferred
- Overnight stay requires approval
- Receipt/PGB submission required
- Fuel is reimbursed at ₹6/km

**Best for:** Extended day trips, nearby cities

---

### OUTSTATION Zone (150+ KM)

**Zone Badge:** Purple - "OUTSTATION"

**Allowances:**
- **Lodging:**
  - Metro cities: ₹2500–3500/night
  - Non-metro cities: ₹2000–3000/night
- **Boarding & Conveyance:** ₹450–650/day
- **Flat Rate Option:** ₹800–1100/day (instead of actuals)

**Rules:**
- Hotel bills must be submitted
- Boarding limit per day
- Multi-day trips allowed with approval
- Choose either actual lodging/boarding OR flat rate (not both)

**Best for:** Multi-day business travel, distant locations

---

## Designation Impact

Your **job designation** determines your entitlement level:

**Executive / Sr Executive** (Level 1)
- HQ: ₹400/day
- EX HQ: ₹350/day
- Outstation: ₹2000–2500 lodging, ₹450 boarding

**Assistant Manager / Deputy Manager** (Level 2)
- HQ: ₹475/day
- EX HQ: ₹425/day
- Outstation: ₹2500 lodging, ₹500 boarding

**Manager** (Level 3)
- HQ: ₹550/day
- EX HQ: ₹500/day
- Outstation: ₹3500 lodging (metro), ₹3000 (non-metro), ₹600 boarding

**Regional Manager+** (Level 4)
- HQ: ₹600/day
- EX HQ: ₹550/day
- Outstation: ₹3500 lodging (metro), ₹3000 (non-metro), ₹650 boarding

---

## Tips

✅ **Select city FIRST:** Entitlements only show when you have a city selected

✅ **Check the rules:** Each zone has different rules, pay attention to approval requirements

✅ **Use flat rate for simplicity:** If actual expenses vary, the flat rate option is faster to claim

✅ **Track fuel receipts:** For EX HQ, fuel is reimbursed at ₹6/km, so keep receipts

✅ **Plan accordingly:** HQ zone doesn't allow overnight claims, plan accordingly

---

## Examples

### Example 1: Day trip to nearby non-metro city (45 KM away)
```
Zone: HQ
Daily Allowance: ₹550 (for Manager)
No fuel, no lodging
Rules: Same-day, PGB mandatory
```

### Example 2: Extended trip to metro city (120 KM away)
```
Zone: EX HQ
Daily Allowance: ₹500 (for Manager)
Fuel: ₹6/km (₹720 for 120 KM)
Overnight approval required
```

### Example 3: Multi-day outstation to non-metro (200 KM away)
```
Zone: OUTSTATION
Lodging: ₹3000/night (Manager, non-metro)
Boarding: ₹600/day OR Flat Rate: ₹1000/day
Hotel bills required
Multi-day approved
```

---

## Troubleshooting

### EntitlementCard not showing?
- Make sure you've selected a city
- Enter a distance > 0 in the KM field

### Wrong allowances showing?
- Check your job designation in your profile
- Check the city is correctly classified (metro vs non-metro)

### Getting an error?
- Ensure you have an active internet connection
- Check that distance is a valid number
- Try selecting the city again

---

## Questions?

Refer to **TRAVEL_ENTITLEMENT_ENGINE_SUMMARY.md** for technical details and configuration options.

