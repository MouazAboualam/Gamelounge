// data/cards.dart
import '../models/card.dart';

class CardData {
  // ========================
  // 🕴️ Mafia Variants (Evil - Kill at Night)
  // ========================

  static final GameCard mafia1 = GameCard(
    id: 'mafia1',
    name: 'Mafia',
    team: 'Evil',
    ability: 'Kill a player each night.',
    description: 'You are part of the evil faction. Each night, you may eliminate one player.',
    isNightAction: true,
    actionOrder: 5,
    canTargetSelf: false,
  );

  static final GameCard mafia2 = GameCard(
    id: 'mafia2',
    name: 'Mafia',
    team: 'Evil',
    ability: 'Kill a player each night.',
    description: 'You are part of the evil faction. Each night, you may eliminate one player.',
    isNightAction: true,
    actionOrder: 5,
    canTargetSelf: false,
  );

  static final GameCard mafia3 = GameCard(
    id: 'mafia3',
    name: 'Mafia',
    team: 'Evil',
    ability: 'Kill a player each night.',
    description: 'You are part of the evil faction. Each night, you may eliminate one player.',
    isNightAction: true,
    actionOrder: 5,
    canTargetSelf: false,
  );

  // ========================
  // 🩺 Doctor (Good - Protect)
  // ========================

  static final GameCard doctor = GameCard(
    id: 'doctor',
    name: 'Doctor',
    team: 'Good',
    ability: 'Protect a player from death each night.',
    description: 'Each night, you can choose one player to protect. They will survive an attack.',
    isNightAction: true,
    actionOrder: 4,
    canTargetSelf: true,
  );

  // ========================
  // 🧍 Villager (Good - No Power)
  // ========================

  static final GameCard villager = GameCard(
    id: 'villager',
    name: 'Villager',
    team: 'Good',
    ability: 'No special ability.',
    description: 'You have no power at night. Use your voice and logic during the day to help find the evil players.',
    isNightAction: false,
    actionOrder: 99,
    canTargetSelf: false,
  );

  // ========================
  // 😈 Jester (Evil - Wants to Be Lynched)
  // ========================

  static final GameCard jester = GameCard(
    id: 'jester',
    name: 'Jester',
    team: 'Evil',
    ability: 'Win by being voted out during the day.',
    description: 'Your goal is to be publicly executed. Act suspiciously to get voted out. Once you die, you win.',
    isNightAction: false,
    actionOrder: 99,
    canTargetSelf: false,
  );

  // ========================
  // 💘 Cupid (Good - Links Players)
  // ========================

  static final GameCard cupid = GameCard(
    id: 'cupid',
    name: 'Cupid',
    team: 'Good',
    ability: 'Link two players in love on Night 1.',
    description: 'On the first night, choose two players. If both are alive, they win together. If one dies, the other dies of heartbreak.',
    isNightAction: true,
    actionOrder: 1,
    canTargetSelf: false,
  );

  // ========================
  // 🎩 Magician (Good - One Kill, One Protect)
  // ========================

  static final GameCard magician = GameCard(
    id: 'magician',
    name: 'Magician',
    team: 'Good',
    ability: 'One-time kill and one-time protection ability.',
    description: 'You can use a magic spell once to kill a player at night, and once to protect someone (including yourself).',
    isNightAction: true,
    actionOrder: 6,
    canTargetSelf: true,
  );

  // ========================
  // ⚪ WhiteMafia (Good - Kill All, Hidden from Detective)
  // ========================

  static final GameCard whiteMafia = GameCard(
    id: 'white_mafia',
    name: 'White Mafia',
    team: 'Good',
    ability: 'Kill a player each night. Detective sees you as Good.',
    description: 'You kill like the Mafia, but your goal is to eliminate everyone except the Detective. The Detective cannot detect your evil nature.',
    isNightAction: true,
    actionOrder: 5,
    canTargetSelf: false,
  );

  // ========================
  // 🏹 Hunter (Good - Dies with Revenge)
  // ========================

  static final GameCard hunter = GameCard(
    id: 'hunter',
    name: 'Hunter',
    team: 'Good',
    ability: 'When you die, you can take one player with you.',
    description: 'If you are killed (night or day), you may immediately choose one player to die with you.',
    isNightAction: false,
    actionOrder: 99,
    canTargetSelf: false,
  );

  // ========================
  // 👑 Tyrant (Evil - Among Villagers, Appears Evil)
  // ========================

  static final GameCard tyrant = GameCard(
    id: 'tyrant',
    name: 'Tyrant',
    team: 'Evil',
    ability: 'You live among villagers but appear Evil to Detective.',
    description: 'You are evil, but blend in with the villagers. The Detective sees you as Evil, but you win with the Evil team.',
    isNightAction: false,
    actionOrder: 99,
    canTargetSelf: false,
  );

  // ========================
  // 🕵️ Hoodlum (Evil - Wins if Two Die)
  // ========================

  static final GameCard hoodlum = GameCard(
    id: 'hoodlum',
    name: 'Hoodlum',
    team: 'Evil',
    ability: 'Choose two players. If both die, you win.',
    description: 'At the start of the game, secretly choose two players. If both are killed (any cause), you win immediately.',
    isNightAction: false,
    actionOrder: 99,
    canTargetSelf: false,
  );

  // ========================
  // 🔢 List of All Cards
  // ========================

  static final List<GameCard> allCards = [
    mafia1,
    mafia2,
    mafia3,
    doctor,
    villager,
    jester,
    cupid,
    magician,
    whiteMafia,
    hunter,
    tyrant,
    hoodlum,
  ];
}