import 'package:bantay_bill/Models/tip_model.dart';

/// Static data source for all saving tips bundled within the app.
/// Tips are available offline — no network call required (Requirement 1.5).
class TipsData {
  // Private constructor to prevent instantiation
  TipsData._();

  static final List<TipModel> allTips = const [
    // ─── Electric Tips (7) ───────────────────────────────────────────────────

    TipModel(
      id: 'elec_001',
      title: 'Unplug Idle Devices',
      shortDescription:
          'Unplug chargers, TVs, and appliances when not in use to eliminate standby power drain.',
      fullDescription:
          'Many electronics and chargers draw power even when turned off or not actively charging — '
          'this is called "standby power" or "phantom load." Over time, these idle devices can account '
          'for 5–10% of your monthly electricity bill. Unplug them from the wall or use a smart power '
          'strip that cuts power automatically when devices are idle.',
      category: 'Electric',
      utilityType: 'electric',
    ),

    TipModel(
      id: 'elec_002',
      title: 'Switch to LED Lighting',
      shortDescription:
          'Replace incandescent bulbs with LED bulbs. LEDs use up to 75% less energy and last longer.',
      fullDescription:
          'LED (Light Emitting Diode) bulbs consume significantly less electricity than traditional '
          'incandescent or fluorescent bulbs. A 10W LED bulb produces the same light as a 60W '
          'incandescent bulb, cutting lighting energy use by about 75%. LEDs also last up to 25 times '
          'longer, reducing both energy costs and replacement frequency.',
      category: 'Electric',
      utilityType: 'electric',
    ),

    TipModel(
      id: 'elec_003',
      title: 'Schedule Your Air Conditioner',
      shortDescription:
          'Use a timer or smart thermostat to run your AC only when needed, cutting cooling costs.',
      fullDescription:
          'Air conditioners are among the biggest electricity consumers in a Filipino household. '
          'Using a programmable timer or smart thermostat to schedule your AC — turning it off '
          'when you leave and on just before you return — can reduce cooling costs by up to 20%. '
          'Set the temperature to 24–26°C for comfort without excessive energy use.',
      category: 'Electric',
      utilityType: 'electric',
    ),

    TipModel(
      id: 'elec_004',
      title: 'Choose Inverter Appliances',
      shortDescription:
          'Inverter-type ACs and refrigerators adjust power use automatically, saving up to 40% energy.',
      fullDescription:
          'Non-inverter appliances run at full power and switch on/off repeatedly, consuming more '
          'electricity. Inverter appliances (refrigerators, air conditioners, washing machines) vary '
          'their motor speed to match demand, running more efficiently and consuming up to 30–40% less '
          'energy. When purchasing new appliances, always look for inverter technology and high energy '
          'efficiency ratings.',
      category: 'Electric',
      utilityType: 'electric',
    ),

    TipModel(
      id: 'elec_005',
      title: 'Cut Standby Power',
      shortDescription:
          'Use smart power strips to cut standby power for entertainment centers and office setups.',
      fullDescription:
          'Entertainment centers — TVs, soundbars, gaming consoles, set-top boxes — collectively '
          'draw standby power 24/7. A smart power strip detects when the main device (e.g., TV) is '
          'turned off and automatically cuts power to peripheral devices. This simple change can save '
          'hundreds of pesos per year without any change in your daily habits.',
      category: 'Electric',
      utilityType: 'electric',
    ),

    TipModel(
      id: 'elec_006',
      title: 'Maximize Natural Light',
      shortDescription:
          'Open curtains during daytime to use natural sunlight instead of artificial lighting.',
      fullDescription:
          'In the Philippines, natural daylight is abundant almost year-round. By keeping curtains '
          'or blinds open during the day, you can illuminate rooms without turning on lights. Use '
          'light-colored walls and reflective surfaces to spread natural light deeper into rooms. '
          'This reduces the need for artificial lighting, cutting your electricity bill during peak '
          'daytime hours.',
      category: 'Electric',
      utilityType: 'electric',
    ),

    TipModel(
      id: 'elec_007',
      title: 'Maintain Your Refrigerator',
      shortDescription:
          'Clean fridge coils and check door seals regularly to keep it running efficiently.',
      fullDescription:
          'Your refrigerator runs 24 hours a day, making it one of the largest electricity consumers '
          'in your home. Dirty condenser coils force the compressor to work harder. Worn door seals '
          'let cold air escape. Clean the coils every 6 months, check and replace door gaskets if '
          'they are cracked or loose, and keep the fridge at least 5 cm away from the wall to allow '
          'proper airflow. These steps can reduce refrigerator energy use by 10–15%.',
      category: 'Electric',
      utilityType: 'electric',
    ),

    // ─── Water Tips (7) ──────────────────────────────────────────────────────

    TipModel(
      id: 'water_001',
      title: 'Fix Leaks Promptly',
      shortDescription:
          'A dripping faucet can waste over 3,000 liters per month. Fix leaks as soon as possible.',
      fullDescription:
          'Even a slow drip from a faucet — one drop per second — wastes approximately 3,000 liters '
          'of water every month. Leaky toilets can waste even more. Regularly check faucets, pipes, '
          'toilet flappers, and valves for leaks. Fixing a leaky faucet is often as simple as '
          'replacing a worn washer, and the savings quickly outweigh the cost of repair.',
      category: 'Water',
      utilityType: 'water',
    ),

    TipModel(
      id: 'water_002',
      title: 'Take Shorter Showers',
      shortDescription:
          'Cutting your shower from 10 to 5 minutes can save up to 60 liters of water per shower.',
      fullDescription:
          'A standard showerhead uses about 9–12 liters of water per minute. Reducing your shower '
          'time from 10 minutes to 5 minutes saves roughly 45–60 liters per shower. For a family '
          'of four, this adds up to thousands of liters saved each month. Consider using a shower '
          'timer or playing a song to keep showers under 5 minutes.',
      category: 'Water',
      utilityType: 'water',
    ),

    TipModel(
      id: 'water_003',
      title: 'Run Full Loads in Washing Machine',
      shortDescription:
          'Only run your washing machine with full loads to maximize water efficiency per wash cycle.',
      fullDescription:
          'Washing machines use roughly 50–80 liters of water per cycle regardless of load size. '
          'By waiting until you have a full load before running the machine, you perform fewer '
          'cycles and use significantly less water overall. If you must wash a partial load, use '
          'the machine\'s load-sensing or small-load setting if available.',
      category: 'Water',
      utilityType: 'water',
    ),

    TipModel(
      id: 'water_004',
      title: 'Collect Rainwater',
      shortDescription:
          'Set up a rain barrel to collect runoff from your roof and reuse it for plants and cleaning.',
      fullDescription:
          'The Philippines receives abundant rainfall. Installing a simple rain barrel under your '
          'downspout can collect hundreds of liters of free water during a single rain event. '
          'Collected rainwater is ideal for watering plants, washing vehicles, and general outdoor '
          'cleaning. A 200-liter barrel costs very little to set up and can save thousands of liters '
          'of tap water each rainy season.',
      category: 'Water',
      utilityType: 'water',
    ),

    TipModel(
      id: 'water_005',
      title: 'Use Drip Irrigation',
      shortDescription:
          'Drip irrigation delivers water directly to plant roots, cutting garden water use by 50%.',
      fullDescription:
          'Traditional overhead watering wastes water through evaporation and runoff. Drip irrigation '
          'delivers water slowly and directly to the root zone of each plant, where it is needed most. '
          'This method can reduce garden water consumption by up to 50% compared to sprinklers or '
          'manual hose watering. Simple drip kits are available at hardware stores and can be connected '
          'to a timer for automated, efficient watering.',
      category: 'Water',
      utilityType: 'water',
    ),

    TipModel(
      id: 'water_006',
      title: 'Turn Off Tap While Brushing',
      shortDescription:
          'Turning off the tap while brushing teeth saves up to 12 liters of water per session.',
      fullDescription:
          'Leaving the tap running while brushing teeth wastes about 6 liters per minute. Over a '
          '2-minute brushing session, this amounts to about 12 liters. For a family brushing twice '
          'a day, this simple habit change can save over 1,700 liters per month. Wet your brush, '
          'turn off the tap, brush, then turn it on briefly to rinse.',
      category: 'Water',
      utilityType: 'water',
    ),

    TipModel(
      id: 'water_007',
      title: 'Install Low-Flow Showerheads',
      shortDescription:
          'Low-flow showerheads use 6–8 liters per minute instead of 12, halving your shower water use.',
      fullDescription:
          'Switching to a low-flow or water-efficient showerhead is one of the simplest upgrades '
          'you can make. Standard showerheads flow at 9–12 liters per minute, while low-flow models '
          'deliver a satisfying shower using only 6–8 liters per minute. Over a year, a family of '
          'four can save tens of thousands of liters of water. Low-flow showerheads are widely '
          'available and inexpensive to install.',
      category: 'Water',
      utilityType: 'water',
    ),

    // ─── General Tips (6) ────────────────────────────────────────────────────

    TipModel(
      id: 'gen_001',
      title: 'Track Your Monthly Usage',
      shortDescription:
          'Monitor your electric and water meters monthly to catch unusual spikes early.',
      fullDescription:
          'Regularly reading your electric and water meters — and comparing them month over month — '
          'helps you spot sudden increases in consumption before they become large bills. An unusual '
          'spike may indicate a hidden leak, a malfunctioning appliance, or a new device drawing '
          'more power than expected. Apps like BantayBill make tracking easy by logging readings '
          'and showing trends over time.',
      category: 'General',
      utilityType: 'both',
    ),

    TipModel(
      id: 'gen_002',
      title: 'Set a Monthly Budget',
      shortDescription:
          'Set budget limits for electricity and water to stay on track and avoid bill shock.',
      fullDescription:
          'Setting a monthly budget for your utility consumption gives you a target to work toward '
          'and an early warning when you are on track to exceed it. Use your last 3–6 months of bills '
          'to establish a realistic baseline, then set a budget slightly below your average to '
          'encourage conservation. Review and adjust your budget every quarter as your usage patterns '
          'change.',
      category: 'General',
      utilityType: 'both',
    ),

    TipModel(
      id: 'gen_003',
      title: 'Use Appliances During Off-Peak Hours',
      shortDescription:
          'Run high-consumption appliances at night to reduce stress on the grid and lower costs.',
      fullDescription:
          'In areas with time-of-use electricity pricing, running major appliances — washing machines, '
          'dishwashers, water heaters — during off-peak hours (typically late evening or early morning) '
          'can lower your electricity cost per kWh. Even without time-of-use pricing, spreading out '
          'appliance use avoids overloading household circuits and reduces wear on the distribution '
          'grid.',
      category: 'General',
      utilityType: 'both',
    ),

    TipModel(
      id: 'gen_004',
      title: 'Educate Your Household',
      shortDescription:
          'Involve everyone at home in conservation habits — small changes by all members add up.',
      fullDescription:
          'Utility conservation is most effective when every member of the household participates. '
          'Share monthly usage reports with your family, set household goals, and celebrate progress. '
          'Children who learn conservation habits early carry them into adulthood. Simple reminders — '
          'like sticky notes on light switches or a shared dashboard — keep conservation top of mind '
          'for everyone.',
      category: 'General',
      utilityType: 'both',
    ),

    TipModel(
      id: 'gen_005',
      title: 'Plant Trees Around Your Home',
      shortDescription:
          'Strategic tree planting provides shade, lowers indoor temperature, and cuts cooling costs.',
      fullDescription:
          'Deciduous trees planted on the west and south sides of your home provide shade during the '
          'hottest parts of the day, reducing indoor temperatures by several degrees. This can '
          'significantly lower your air conditioning load — and your electricity bill — during the '
          'hot summer months. Trees also help collect and absorb rainwater, reducing runoff and '
          'contributing to local groundwater recharge.',
      category: 'General',
      utilityType: 'both',
    ),

    TipModel(
      id: 'gen_006',
      title: 'Schedule Regular Appliance Maintenance',
      shortDescription:
          'Annual servicing of ACs, water heaters, and pumps keeps them running at peak efficiency.',
      fullDescription:
          'Appliances that are not regularly serviced gradually lose efficiency — an air conditioner '
          'with dirty filters can use up to 15% more electricity than a clean one. A water pump with '
          'worn seals may run longer than necessary. Schedule annual maintenance for your major '
          'appliances: clean or replace AC filters, flush water heaters to remove sediment, inspect '
          'pump seals, and have refrigerant levels checked. The cost of maintenance is almost always '
          'less than the savings in utility bills.',
      category: 'General',
      utilityType: 'both',
    ),
  ];
}
