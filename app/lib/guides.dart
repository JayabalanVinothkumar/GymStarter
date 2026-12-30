/// Warm-ups and stretches per muscle, common questions, and the free guides on the shelf.
library;

/// Muscle id: how to warm it up, how to stretch it afterwards.
const care = <String, (String, String)>{
  'chest': ('Swing both arms forward and back 10 times, then do 8 easy push-ups against a wall.', 'Forearm on a door frame, elbow at shoulder height. Turn your body away.'),
  'front': ('Draw 10 slow circles with your arms in each direction.', 'Hold your hands behind your back, straighten the arms and lift them a little.'),
  'side': ('Lift your empty arms out to the side and overhead 12 times.', 'Pull one arm across your chest with the other hand.'),
  'rear': ('Open your arms wide and close them in front of you 15 times.', 'Pull one arm across your chest and let the shoulder blade slide forward.'),
  'biceps': ('Bend and straighten your arms 15 times without weight.', 'Palm flat on a wall behind you, thumb up. Turn away until the arm pulls lightly.'),
  'triceps': ('Do 10 easy push-aways from a table edge with your elbows close.', 'Reach one hand down between your shoulder blades. Push the elbow back with the other hand.'),
  'forearms': ('Make fists and open them 15 times, then circle your wrists.', 'Arm straight, palm up. Pull the fingers back with the other hand.'),
  'upperback': ('Pull your shoulder blades together and let go 12 times.', 'Hug yourself and round your upper back.'),
  'lats': ('Reach one arm overhead and lean to the other side, 8 times each.', 'Hold a door frame or a post with both hands, sit back and let your arms get long.'),
  'lowerback': ('On hands and knees, round your back and let it sink again, 8 times.', 'Lie on your back and hug both knees to your chest.'),
  'abs': ('Lie on your back and press it into the floor for 3 breaths, 5 times.', 'Lie on your front and prop yourself up on your forearms.'),
  'obliques': ('Turn your upper body left and right 10 times, hips still.', 'Stand tall, one arm overhead, and lean to the other side.'),
  'hipflexors': ('March on the spot with high knees, 20 steps.', 'Kneel on one knee, tuck your hips under and shift forward.'),
  'glutes': ('Do 10 hip lifts lying on your back.', 'Lie down, put one ankle on the other knee and pull that leg towards you.'),
  'quads': ('Do 10 half squats without weight.', 'Hold a wall and pull one heel to your bottom.'),
  'hams': ('Push your hips back and stand up again, 10 times.', 'One heel on a low step, leg straight. Lean forward from the hips.'),
  'adductors': ('Shift from side to side in a wide stance, 8 times each.', 'Sit with the soles of your feet together and let your knees sink.'),
  'calves': ('Rise onto your toes 15 times.', 'Hands on a wall, one leg back, heel on the floor. Lean in.'),
  'shins': ('Stand on your heels and lift your toes 15 times.', 'Kneel with your feet flat behind you and sit back on your heels, only as far as it feels good.'),
};

/// The answers follow the guidelines listed under Learn.
const questions = <(String, String)>[
  ('How often should I train?', 'Two or three times a week is enough to get clearly stronger. Every muscle likes to be trained about twice a week. More days only help if you still sleep and recover well.'),
  ('How heavy should I start?', 'So light that you could do 3 or 4 more good reps at the end of the set. The app suggests a first weight from your profile. If it feels wrong, change it. The next suggestion follows what you really did.'),
  ('When do I add weight?', 'When every set reaches the top number of reps and still looks clean. The app then suggests the next step up. If you miss the reps twice, it goes back a little.'),
  ('How many sets does a muscle need in a week?', 'Even 4 sets a week build muscle in beginners. Around 10 give most people a good result. Above 20 there is little extra for a lot of work. The 12-week plan shows the number for every muscle.'),
  ('What is the estimated one-rep max?', 'The weight you could probably lift once, worked out from a set of several reps: weight × (1 + reps ÷ 30). It lets you compare 20 kg for 10 reps with 25 kg for 5. You never have to test it.'),
  ('Can I get strong at home without equipment?', 'Yes, above all in the first year. Squats, lunges, push-ups and bridges work the big muscles. Pulling is harder without equipment, so a pair of dumbbells is the first thing worth buying.'),
  ('Machines or free weights?', 'Both build muscle. Machines guide the movement and are easy to learn. Free weights also train balance. Start with what feels safe and mix later.'),
  ('How long should I rest between sets?', 'About 60 to 90 seconds for smaller exercises and up to 2 or 3 minutes for heavy ones. The timer starts by itself, and you can add or take away 15 seconds.'),
  ('Do I need to be sore for it to work?', 'No. Soreness mostly means that something was new. It gets less after a few weeks, and you still make progress.'),
  ('Will lifting make me bulky?', 'Not by accident. Large muscles take years of hard training and a lot of food. What you notice first is that everyday things feel lighter.'),
  ('Cardio before or after weights?', 'A few easy minutes before to get warm, longer cardio after. If running is your main goal, do it first or on another day.'),
  ('Do I need protein powder?', 'No. It is only a handy way to get protein. Dal, curd, eggs, fish, tofu or chicken do the same job.'),
  ('What if I miss a week?', 'Nothing is lost. Carry on with the next workout. After more than 10 days away, the app starts you a little lighter.'),
  ('What does gold on the figure mean?', 'Red is muscle at rest. Gold is what works in the exercise you see: the brighter, the more. It shows the usual role of each muscle and is not a measurement.'),
];

/// Free to read. (title, who made it, what is inside, address)
const shelf = <(String, String, String, String)>[
  ('Strength exercises', 'NHS, United Kingdom', 'What counts as strength training and how much of it you need.', 'https://www.nhs.uk/live-well/exercise/strength-exercises/'),
  ('Strength and flexibility', 'NHS, United Kingdom', 'Simple moves for home, step by step.', 'https://www.nhs.uk/live-well/exercise/how-to-improve-strength-flexibility/'),
  ('Sitting exercises', 'NHS, United Kingdom', 'A gentle start on a chair.', 'https://www.nhs.uk/live-well/exercise/sitting-exercises/'),
  ('Healthy through movement', 'gesund.bund.de, Germany', 'The German health ministry on moving more, in English and German.', 'https://gesund.bund.de/en/gesund-durch-bewegung'),
  ('How much activity adults need', 'CDC, United States', 'The weekly targets, with examples.', 'https://www.cdc.gov/physical-activity-basics/guidelines/index.html'),
  ('The complete strength guide', 'Stronger by Science', 'A long read on how strength grows over the years.', 'https://www.strongerbyscience.com/complete-strength-training-guide/'),
  ('How to squat', 'Stronger by Science', 'The squat from every side: body shape, depth and fixes.', 'https://www.strongerbyscience.com/how-to-squat/'),
  ('Muscle building basics', 'The Fitness Wiki', 'Routines and answers, written by lifters.', 'https://thefitness.wiki/routines/strength-training-muscle-building/'),
  ('Bodyweight routine', 'Bodyweight Fitness community', 'A full plan with little more than a bar.', 'https://redditbwf.github.io/wiki/recommended_routine.html'),
  ('Basic beginner barbell plan', 'Liftosaur', 'Three days a week with a barbell.', 'https://liftosaur.com/programs/basicBeginner'),
  ('Exercise library', 'American Council on Exercise', 'Hundreds of exercises with pictures.', 'https://www.acefitness.org/resources/everyone/exercise-library/'),
  ('Exercise and muscle directory', 'ExRx', 'Dry, exact and very complete.', 'https://exrx.net/Notes/Notes'),
  ('Training for endurance', 'The Open University', 'A free course on stamina.', 'https://www.open.edu/openlearn/health-sports-psychology/training-endurance-sport-and-fitness'),
  ('Anatomy and physiology', 'OpenStax', 'A free university textbook. Start with the chapters on muscle.', 'https://openstax.org/details/books/anatomy-and-physiology-2e'),
  ('Nutrition', 'OpenStax', 'A free university textbook on food.', 'https://openstax.org/books/nutrition/pages/index'),
];
