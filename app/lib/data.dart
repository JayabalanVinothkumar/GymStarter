/// All the content of First Rep. Plain data, no logic.
library;

import 'more.dart';
import 'muscles.dart';

/// Every exercise, the first set and the later ones.
final Map<String, Map<String, dynamic>> exercises = {
  ..._first,
  for (final e in moreExercises.entries)
    e.key: {
      ...e.value,
      'works': [for (final (i, (k, _)) in workOf(e.key).where((m) => m.$2 == 3).indexed) i == 0 ? muscles[k]!.name : muscles[k]!.name.toLowerCase()].join(', '),
    },
};

/// What you need for an exercise: none, db (dumbbells) or gym.
String gearOf(String id) => exercises[id]!['gear'] ?? _gear[id] ?? 'gym';
const _gear = {
  'pushup': 'none', 'stepup': 'none', 'bridge': 'none', 'calf': 'none', 'deadbug': 'none', 'plank': 'none', 'balance': 'none', //
  'goblet': 'db', 'rdl': 'db', 'curl': 'db',
};
const gears = {'none': 'No equipment', 'db': 'Dumbbells', 'gym': 'Full gym'};

/// Whether an exercise can be done with this equipment.
bool hasGear(String gear, String id) => gears.keys.toList().indexOf(gearOf(id)) <= gears.keys.toList().indexOf(gear);

const Map<String, Map<String, dynamic>> _first = {
  'legpress': {
    'n': 'Leg press',
    'de': 'Beinpresse',
    'unit': 'kg',
    'step': 5,
    'start': 0.5,
    'big': 1,
    'avoid': ['knee'],
    'works': 'Thighs and glutes',
    'alt': ['goblet', 'stepup', 'bridge'],
    'setup': 'Slide the seat until your knees bend to about 90 degrees. Feet flat, hip width, in the middle of the plate.',
    'do': [
      'Press through your whole foot until your legs are almost straight.',
      'Stop just before the knees lock.',
      'Come back slowly, about 3 seconds.',
    ],
    'err': [
      'Lower back peeling off the pad: move the seat back a notch.',
      'Knees falling inwards: push them out over your toes.',
    ],
  },
  'goblet': {
    'n': 'Goblet squat',
    'de': 'Kniebeuge mit Kurzhantel',
    'unit': 'kg',
    'step': 2,
    'start': 0.1,
    'big': 1,
    'avoid': ['knee', 'back'],
    'works': 'Thighs, glutes, core',
    'alt': ['legpress', 'stepup', 'bridge'],
    'setup': 'Hold one dumbbell upright against your chest. Feet a bit wider than your hips, toes slightly out.',
    'do': [
      'Sit down between your knees, chest up.',
      'Go as low as your back stays flat.',
      'Push the floor away to stand.',
    ],
    'err': ['Heels lifting: go less deep.', 'Dumbbell drifting forward: keep it touching your chest.'],
  },
  'stepup': {
    'n': 'Step-up',
    'de': 'Step-up auf die Box',
    'unit': 'bw',
    'big': 1,
    'avoid': ['knee'],
    'works': 'Thighs, glutes, balance',
    'alt': ['legpress', 'bridge'],
    'setup': 'Find a box or step no higher than your knee. Stand close to it.',
    'do': [
      'Put your whole foot on the box.',
      'Stand up using the top leg.',
      'Lower yourself slowly. Do all reps on one leg, then switch.',
    ],
    'err': ['Bouncing off the back foot: use a lower step.'],
  },
  'rdl': {
    'n': 'Dumbbell Romanian deadlift',
    'de': 'Rumänisches Kreuzheben',
    'unit': 'kg',
    'step': 2,
    'start': 0.12,
    'big': 1,
    'avoid': ['back'],
    'per': 'per hand',
    'works': 'Back of the legs, glutes',
    'alt': ['bridge', 'legcurl'],
    'setup': 'Stand tall with a dumbbell in each hand, knees slightly bent.',
    'do': [
      'Push your hips straight back, as if closing a door with them.',
      'Slide the weights down your thighs to just below the knee.',
      'Squeeze your glutes to stand up.',
    ],
    'err': ['Rounding your back: go less low and use less weight.', 'Turning it into a squat: the knees hardly move.'],
  },
  'bridge': {
    'n': 'Glute bridge',
    'de': 'Beckenheben',
    'unit': 'bw',
    'avoid': [],
    'works': 'Glutes, back of the legs',
    'alt': ['legcurl', 'rdl'],
    'setup': 'Lie on a mat, knees bent, feet flat and close to your hips.',
    'do': [
      'Press through your heels and lift your hips.',
      'Hold for 1 second at the top, squeezing your glutes.',
      'Lower slowly.',
    ],
    'err': ['Arching your lower back: stop when shoulders, hips and knees line up.'],
  },
  'legcurl': {
    'n': 'Seated leg curl',
    'de': 'Beinbeuger sitzend',
    'unit': 'kg',
    'step': 5,
    'start': 0.2,
    'avoid': [],
    'works': 'Back of the legs',
    'alt': ['bridge', 'rdl'],
    'setup': 'Line your knees up with the turning point of the machine. The roller sits just above your heels.',
    'do': ['Pull the roller down and under you.', 'Pause for a moment.', 'Let it come back slowly.'],
    'err': ['Hips lifting off the seat: use less weight.'],
  },
  'chestpress': {
    'n': 'Chest press machine',
    'de': 'Brustpresse',
    'unit': 'kg',
    'step': 5,
    'start': 0.2,
    'big': 1,
    'avoid': [],
    'works': 'Chest, shoulders, triceps',
    'alt': ['pushup'],
    'setup': 'Set the seat so the handles are at mid-chest height. Back and head on the pad.',
    'do': [
      'Pull your shoulders back and down.',
      'Press until your arms are almost straight.',
      'Come back slowly until you feel a light stretch.',
    ],
    'err': ['Shoulders creeping up to your ears: lower the seat or the weight.'],
  },
  'pushup': {
    'n': 'Incline push-up',
    'de': 'Liegestütz erhöht',
    'unit': 'bw',
    'avoid': ['shoulder', 'wrist'],
    'works': 'Chest, triceps, core',
    'alt': ['chestpress'],
    'setup': 'Hands on a bench or a fixed bar, a bit wider than your shoulders. Body in one straight line.',
    'do': [
      'Lower your chest towards the bench.',
      'Keep your elbows at about 45 degrees.',
      'Push back up. The higher your hands, the easier it is.',
    ],
    'err': ['Hips sagging: tighten your stomach and glutes.'],
  },
  'row': {
    'n': 'Seated cable row',
    'de': 'Rudern am Kabelzug',
    'unit': 'kg',
    'step': 5,
    'start': 0.25,
    'big': 1,
    'avoid': [],
    'works': 'Upper back, biceps',
    'alt': ['latpull', 'facepull'],
    'setup': 'Feet on the plate, knees slightly bent. Sit tall with straight arms.',
    'do': [
      'Pull the handle to your belly button.',
      'Squeeze your shoulder blades together.',
      'Let your arms go long again, slowly.',
    ],
    'err': ['Rocking back and forth: keep your chest still and use less weight.'],
  },
  'latpull': {
    'n': 'Lat pulldown',
    'de': 'Latzug',
    'unit': 'kg',
    'step': 5,
    'start': 0.3,
    'big': 1,
    'avoid': [],
    'works': 'Back, biceps',
    'alt': ['row', 'facepull'],
    'setup': 'Set the pad so it holds your thighs down. Hold the bar a bit wider than your shoulders.',
    'do': [
      'Lean back very slightly, chest up.',
      'Pull the bar to the top of your chest.',
      'Let it rise slowly until your arms are straight.',
    ],
    'err': ['Pulling behind the neck: always pull to the front.', 'Swinging: use less weight.'],
  },
  'facepull': {
    'n': 'Cable face pull',
    'de': 'Face Pull am Kabelzug',
    'unit': 'kg',
    'step': 2.5,
    'start': 0.1,
    'avoid': [],
    'works': 'Rear shoulders, posture',
    'alt': ['row'],
    'setup': 'Rope at face height on the cable tower. Step back until your arms are straight.',
    'do': ['Pull the rope towards your forehead.', 'Let your elbows travel wide.', 'Return slowly.'],
    'err': ['Leaning back to pull: use less weight.'],
  },
  'shoulderpress': {
    'n': 'Shoulder press machine',
    'de': 'Schulterpresse',
    'unit': 'kg',
    'step': 2.5,
    'start': 0.12,
    'avoid': ['shoulder'],
    'works': 'Shoulders, triceps',
    'alt': ['facepull'],
    'setup': 'Seat height so the handles start level with your shoulders. Back on the pad.',
    'do': ['Press up until your arms are almost straight.', 'Keep your ribs down.', 'Lower slowly to ear height.'],
    'err': ['Arching your back: use less weight.'],
  },
  'curl': {
    'n': 'Dumbbell curl',
    'de': 'Bizepscurl',
    'unit': 'kg',
    'step': 1,
    'start': 0.06,
    'avoid': ['wrist'],
    'per': 'per hand',
    'works': 'Biceps',
    'alt': ['facepull'],
    'setup': 'Stand tall, a dumbbell in each hand, palms forward.',
    'do': ['Curl the weights up without moving your elbows.', 'Lower for about 3 seconds.'],
    'err': ['Swinging your body: use less weight.'],
  },
  'pushdown': {
    'n': 'Cable triceps pushdown',
    'de': 'Trizepsdrücken am Kabel',
    'unit': 'kg',
    'step': 2.5,
    'start': 0.13,
    'avoid': [],
    'works': 'Back of the arms',
    'alt': ['pushup'],
    'setup': 'Bar or rope at the top of the cable tower. Elbows tucked to your sides.',
    'do': ['Push down until your arms are straight.', 'Only your forearms move.', 'Let it come up slowly.'],
    'err': ['Elbows drifting forward: step closer and use less weight.'],
  },
  'calf': {
    'n': 'Standing calf raise',
    'de': 'Wadenheben',
    'unit': 'bw',
    'avoid': [],
    'works': 'Calves, ankles',
    'alt': ['bridge'],
    'setup': 'Balls of your feet on a step, heels hanging off. Hold on to something.',
    'do': ['Rise as high as you can.', 'Pause for 1 second.', 'Lower until you feel a stretch.'],
    'err': ['Bouncing: slow down.'],
  },
  'deadbug': {
    'n': 'Dead bug',
    'de': 'Käferübung',
    'unit': 'bw',
    'avoid': [],
    'works': 'Deep core, protects your back',
    'alt': ['plank'],
    'reps': [6, 10],
    'per2': 'each side',
    'setup': 'Lie on a mat, arms up to the ceiling, knees bent above your hips.',
    'do': [
      'Press your lower back into the mat.',
      'Stretch one leg and the opposite arm away.',
      'Come back and switch sides.',
    ],
    'err': ['Lower back lifting: do not stretch as far.'],
  },
  'plank': {
    'n': 'Plank',
    'de': 'Unterarmstütz',
    'unit': 'sec',
    'avoid': ['shoulder'],
    'works': 'Core',
    'alt': ['deadbug'],
    'reps': [20, 40],
    'setup': 'Forearms on a mat, elbows under your shoulders.',
    'do': [
      'Lift your hips until your body is one straight line.',
      'Squeeze your glutes and keep breathing.',
      'Stop when your hips start to sink.',
    ],
    'err': ['Holding your breath: count out loud.', 'Too hard: put your knees down.'],
  },
  'balance': {
    'n': 'One-leg stand',
    'de': 'Einbeinstand',
    'unit': 'sec',
    'avoid': [],
    'works': 'Balance',
    'alt': ['calf'],
    'reps': [15, 30],
    'per2': 'each leg',
    'setup': 'Stand next to a wall or a rail you can grab.',
    'do': ['Lift one foot off the floor.', 'Look at one fixed point.', 'Switch legs.'],
    'err': ['Wobbling: keep one finger on the wall.'],
  },
};

const Map<String, Map<String, dynamic>> cardioMachines = {
  'walk': {
    'n': 'Incline walk',
    'de': 'Laufband',
    'how': 'Treadmill at 4.5 to 5.5 km/h with 3 to 6% incline. Clip on the red safety cord. Do not hold the rails if you can avoid it.',
  },
  'bike': {
    'n': 'Exercise bike',
    'de': 'Fahrradergometer',
    'how': 'Seat at hip height, so your knee stays slightly bent at the bottom. Aim for 70 to 80 turns a minute.',
  },
  'cross': {
    'n': 'Cross trainer',
    'de': 'Crosstrainer',
    'how': 'Stand tall and push the handles as well as the pedals. It is kind to knees and ankles.',
  },
};

const List<Map<String, dynamic>> kitItems = [
  {
    'id': 'shoes',
    'tier': 'need',
    'n': 'Clean indoor trainers',
    'eur': [40, 80],
    'why': 'Flat, firm soles are best for lifting. Many gyms do not allow street shoes, so keep this pair for the gym.',
  },
  {
    'id': 'clothes',
    'tier': 'need',
    'n': 'Two sets of sportswear',
    'eur': [30, 60],
    'why': 'A breathable top and shorts or leggings you can squat in. Two sets, so one can be in the wash.',
  },
  {
    'id': 'bra',
    'tier': 'need',
    'if': 'f',
    'n': 'Sports bra',
    'eur': [20, 45],
    'why': 'Medium support is enough for weights. Choose high support if you will run.',
  },
  {
    'id': 'towelbig',
    'tier': 'need',
    'n': 'Large gym towel',
    'eur': [8, 15],
    'why': 'It covers the bench and machine pads. In Germany a towel is compulsory in most gyms.',
  },
  {
    'id': 'lock',
    'tier': 'need',
    'n': 'Padlock for the locker',
    'eur': [6, 12],
    'why': 'A small lock with about a 5 mm shackle fits most lockers. A number lock means no key to lose. Some gyms use coins or a wristband: ask first.',
  },
  {
    'id': 'bottle',
    'tier': 'need',
    'n': 'Water bottle, 0.7 to 1 litre',
    'eur': [8, 20],
    'why': 'Closed lid, no glass. Many gyms have a refill tap.',
  },
  {
    'id': 'bag',
    'tier': 'need',
    'n': 'Gym bag',
    'eur': [0, 30],
    'why': 'Any backpack works. A side pocket for shoes is nice.',
  },
  {
    'id': 'shower',
    'tier': 'need',
    'n': 'Shower things and flip-flops',
    'eur': [8, 20],
    'why': 'Second towel, shower gel, flip-flops for the wet floor, deodorant, plastic bag for sweaty clothes.',
  },
  {
    'id': 'headphones',
    'tier': 'later',
    'n': 'Headphones',
    'eur': [20, 60],
    'why': 'Useful if you train alone. The ones you own are fine.',
  },
  {
    'id': 'gloves',
    'tier': 'later',
    'n': 'Lifting gloves or grips',
    'eur': [10, 20],
    'why': 'Only if your hands hurt after a few weeks. Most people never need them.',
  },
  {
    'id': 'protein',
    'tier': 'later',
    'n': 'Protein powder',
    'eur': [20, 35],
    'why': 'It is just convenient food. Buy it only if you keep missing your protein target.',
  },
  {
    'id': 'band',
    'tier': 'later',
    'n': 'Resistance band',
    'eur': [6, 15],
    'why': 'Good for warm-ups and for days when you cannot get to the gym.',
  },
  {
    'id': 'belt',
    'tier': 'skip',
    'n': 'Lifting belt',
    'why': 'For heavy barbell lifts. You are months away from needing one.',
  },
  {
    'id': 'preworkout',
    'tier': 'skip',
    'n': 'Pre-workout drinks and fat burners',
    'why': 'Mostly caffeine and marketing. Sleep and food do more.',
  },
  {
    'id': 'plan',
    'tier': 'skip',
    'n': 'A year of personal training up front',
    'why': 'Try one or two sessions first. A free introduction is often included.',
  },
];

const List<Map<String, dynamic>> prepGroups = [
  {
    't': 'This week',
    'items': [
      ['trial', 'Book a trial session or an introduction (Probetraining)'],
      ['doctor', 'See your doctor first, because of your health answer', 'health'],
      ['visit', 'Visit the gym at the time you plan to train and see how full it is'],
      ['contract', 'Read the contract: minimum term, notice period, extra fees'],
      ['buy', 'Buy the must-have items from your Bag list'],
      ['calendar', 'Block your training days in your calendar'],
    ],
  },
  {
    't': 'The day before',
    'items': [
      ['pack', 'Pack your bag and put it by the door'],
      ['read', 'Look at your first workout in this app'],
      ['sleep', 'Go to bed on time. Aim for 7 hours or more'],
    ],
  },
  {
    't': 'On the day',
    'items': [
      ['eat', 'Eat a normal meal 2 to 3 hours before, or a banana 45 minutes before'],
      ['water', 'Drink a big glass of water'],
      ['phone', 'Charge your phone. You will log your sets here'],
      ['card', 'Take your ID, membership card or booking code'],
    ],
  },
];

const List<String> askBefore = [
  'What is the total cost per month, including any yearly or start-up fee?',
  'How long is the minimum term, and how do I cancel?',
  'Can I try it for a day or a month before I sign?',
  'Is an introduction with a trainer included?',
  'When is it busiest?',
  'Do I need my own padlock and towel?',
  'Can I pause the contract if I am ill or travelling?',
  'Are showers, courses and water included?',
];

const List<Map<String, String>> dayOne = [
  {
    't': 'Check in at the desk',
    'b': 'Say it is your first time and ask for a quick tour. Staff hear this every day.',
    'say': 'Hallo, ich bin zum ersten Mal hier. Können Sie mir kurz alles zeigen?',
    'en': 'Hi, this is my first time here. Could you show me around?',
  },
  {
    't': 'Find your locker',
    'b': 'Change, lock your things away and take only your towel, bottle and phone. Take a photo of your locker number.',
  },
  {
    't': 'Walk one full lap',
    'b': 'Before you touch anything, find the treadmills, the machines, the dumbbells, the mats and the toilets. It takes 3 minutes and makes the room feel smaller.',
  },
  {
    't': 'Warm up for 5 minutes',
    'b': 'Walk on a treadmill or ride a bike. You should be able to speak in full sentences.',
  },
  {
    't': 'Set up your first machine',
    'b': 'Read the picture on the machine. Move the seat first, then put the pin in a light weight. Lay your towel on the pad.',
  },
  {
    't': 'Do one practice set',
    'b': 'Use the lightest weight for 10 slow reps. You are learning the path, not testing your strength.',
  },
  {
    't': 'Do your working sets',
    'b': 'Pick a weight you could lift about 4 more times when you stop. Breathe out when you push or pull. Rest 90 seconds between sets.',
  },
  {
    't': 'Wipe and move on',
    'b': 'Wipe the pads, put weights back, and go to the next exercise in the app. If a machine is taken, ask how many sets are left or swap it here.',
    'say': 'Wie viele Sätze hast du noch?',
    'en': 'How many sets do you have left?',
  },
  {
    't': 'Cool down',
    'b': 'Walk slowly for 3 minutes, then stretch your thighs, chest and back for 30 seconds each.',
  },
  {
    't': 'Leave feeling you could do more',
    'b': 'That is the goal of day one. Eat a normal meal with protein, and expect sore muscles tomorrow or the day after.',
  },
];

const List<Map<String, dynamic>> learnPages = [
  {
    'id': 'manners',
    't': 'Gym manners',
    'd': 'The unwritten rules, written down',
    'b': [
      ['Towel on every pad', 'Lay it down before you sit or lie on anything.'],
      ['Put weights back', 'Dumbbells to their number, plates to their tree.'],
      ['Share the machine', 'If someone is waiting, let them do a set while you rest.'],
      ['Do not sit and scroll', 'Rest next to the machine if you rest for more than 2 minutes.'],
      ['Leave space', 'Do not stand between someone and the mirror, or right at the dumbbell rack.'],
      ['No photos of others', 'Never film other people. Changing rooms are phone-free.'],
      ['Nobody is watching you', 'Everyone is busy with their own workout. Asking for help is normal.'],
    ],
  },
  {
    'id': 'words',
    't': 'Gym words',
    'd': 'Rep, set, stack and more',
    'b': [
      ['Rep (Wiederholung)', 'One full movement, down and up.'],
      ['Set (Satz)', 'A group of reps without a break. 2 × 10 means two sets of ten.'],
      ['Rest (Pause)', 'The break between sets.'],
      ['Reps in reserve', 'How many more you could have done. Beginners stop with 3 to 4 left.'],
      ['Weight stack', 'The block of plates in a machine. You choose with a pin.'],
      ['Free weights (Freihanteln)', 'Dumbbells and barbells.'],
      ['Compound exercise', 'Works several joints at once, like a leg press or row.'],
      ['Progressive overload', 'Doing slightly more over time. The app plans this for you.'],
      ['Spotter', 'Someone who helps if a lift gets stuck.'],
    ],
  },
  {
    'id': 'sore',
    't': 'Sore or injured?',
    'd': 'What is normal and when to stop',
    'b': [
      [
        'Normal soreness',
        'A dull ache in the muscles you trained, worst after 24 to 72 hours. Light movement helps. You can train other muscles.',
      ],
      [
        'Not normal',
        'Sharp or sudden pain, pain in a joint, swelling, numbness, or pain on one side only. Stop that exercise and mark "It hurt" in the app.',
      ],
      [
        'Stop training and get help now',
        'Chest pain or pressure, fainting, severe breathlessness, or a sudden severe headache. Call 112 in Europe.',
      ],
      [
        'See a doctor quickly',
        'Very severe muscle pain or swelling with dark, cola-coloured urine after training.',
      ],
      ['When you are ill', 'With fever, or symptoms in your chest or stomach, stay home. Come back lighter.'],
    ],
  },
  {
    'id': 'phrases',
    't': 'German for the gym',
    'd': 'Short phrases that help',
    'b': [
      ['Ist das Gerät frei?', 'Is this machine free?'],
      ['Wie viele Sätze hast du noch?', 'How many sets do you have left?'],
      ['Können wir uns abwechseln?', 'Can we take turns?'],
      ['Können Sie mir das Gerät erklären?', 'Can you explain this machine to me?'],
      ['Können Sie kurz auf meine Technik schauen?', 'Could you check my technique?'],
      ['Kannst du mir kurz helfen?', 'Can you help me for a second?'],
      ['Ich möchte ein Probetraining machen.', 'I would like a trial session.'],
      ['Wie lange ist die Mindestlaufzeit?', 'How long is the minimum term?'],
    ],
  },
];

const Map<String, Map<String, List<String>>> foods = {
  'indian': {
    'all': [
      'Dal or sambar with rice and a big portion of vegetables',
      'Chana or rajma with 2 rotis',
      'Idli or dosa with extra sambar',
      'Sprouts sundal as a snack',
    ],
    'veg': ['Paneer or curd with your rice', 'Thick curd or skyr with fruit'],
    'egg': ['Egg curry or a 3-egg masala omelette'],
    'meat': ['Fish curry with rice', 'Chicken curry, more chicken than gravy'],
    'vegan': ['Tofu bhurji with roti', 'Soya chunk curry'],
  },
  'europe': {
    'all': [
      'Lentil soup with wholegrain bread',
      'Bean and vegetable chilli',
      'Oats with nuts and fruit',
      'Hummus with bread and raw vegetables',
    ],
    'veg': ['Skyr or low-fat quark with berries', 'Cottage cheese on rye bread'],
    'egg': ['Two boiled eggs on wholegrain bread'],
    'meat': ['Chicken, potatoes and vegetables', 'Salmon with rice'],
    'vegan': ['Tofu stir-fry with rice', 'Soy yoghurt with nuts'],
  },
};

const List<List<String>> anatomySources = [
  ['BodyParts3D', 'https://dbarchive.biosciencedbc.jp/en/bodyparts3d/desc.html'],
  ['open-anatomy-3d', 'https://github.com/MervinR07/open-anatomy-3d'],
  ['CC Attribution 4.0 licence', 'https://creativecommons.org/licenses/by/4.0/'],
];

const List<List<String>> sources = [
  [
    'World Health Organization: physical activity recommendations',
    'https://www.who.int/initiatives/behealthy/physical-activity',
  ],
  [
    'American College of Sports Medicine: 2026 resistance training guidelines',
    'https://acsm.org/resistance-training-guidelines-update-2026/',
  ],
];

