// ignore_for_file: constant_identifier_names, non_constant_identifier_names

part of '../moderation.dart';

const List<String> _SUFFIX_LATIN = ['s', 'es', 'ed', 'd', 'er', 'ers', 'ing', 'in', 'y', 'ie', 'ies', 'ier', 'z', 'a', 'ah', 'ass'];
const List<String> _SUFFIX_INDIC = [
  "\u{9B0}",
  "\u{9C7}\u{9B0}",
  "\u{995}\u{9C7}",
  "\u{9C7}\u{9B0}\u{9C7}",
  "\u{9B0}\u{9BE}",
  "\u{9C7}\u{9B0}\u{9BE}",
  "\u{9A6}\u{9C7}\u{9B0}",
  "\u{99F}\u{9BE}",
  "\u{99F}\u{9BF}",
  "\u{997}\u{9C1}\u{9B2}\u{9CB}",
  "\u{997}\u{9C1}\u{9B2}\u{9BE}",
  "\u{987}",
  "\u{993}",
  "\u{9C7}",
  "\u{9C7}\u{987}",
  "\u{9BE}",
  "\u{915}\u{940}",
  "\u{915}\u{947}",
  "\u{915}\u{93E}",
  "\u{915}\u{94B}",
  "\u{94B}\u{902}",
  "\u{947}\u{902}",
  "\u{947}\u{902}",
];
const List<String> _SUFFIX_BN_LATIN = ['r', 'er', 'ke', 'ra', 'der', 'ta', 'ti', 'gulo', 'i', 'o', 'e', 'ei', 'ke', 's'];

final Set<String> _SECOND_PERSON = "you your youre yours yourself u ur urs ya yall thou thee thy tui tor tore toke toder toder tumi tomar tomake tomra tomader apni apnar apnake tu tera teri tere tujhe tujhko tum tumhara tumhari tumhare tumhe tumko aap aapka aapko tumse tujhse তুই তোর তোকে তোদের তুমি তোমার তোমাকে তোমরা আপনি আপনার আপনাকে तू तेरा तेरी तेरे तुझे तुम तुम्हारा तुम्हारी तुम्हें आप आपका tu tú eres vos ti ustedes usted te toi ton ta tes vous votre du dein deine deinen dich dir ihr sie voce você vc teu tua sua انت انتي انتم يا إنت kamu kau engkau anda lu lo loe elu ikaw ka mo nyo ты тебя тебе твой твоя вы ty ciebie ci twoj sen sana seni senin siz 你 您 你们 너 니 당신 お前 貴様 あなた"
    .split(_ws)
    .toSet();
final Set<String> _SEX_CUES = 'suck sucks sucking lick licks ride riding fuck fucking bang banging horny naked nude nudes sex sexy porn cum jerk blow hard wet touch show send pic pics wanna want my me daddy mommy bed'
    .split(' ')
    .toSet();
final Set<String> _META_CUES = 'word words term terms slur slurs called meaning means define definition etymology offensive swear swearing profanity profane insult insulting quote quoted quoting'
    .split(' ')
    .toSet();

final Set<String> _SEX_PREV = 'same opposite both either biological assigned gender unisex binary'.split(' ').toSet();
final Set<String> _SEX_NEXT = 'education ed discrimination ratio chromosome chromosomes determination equality difference differences gender'
    .split(' ')
    .toSet();

final Set<String> _FILLER =
    ('i am im a an the my me mine your ur you u love loves like likes want wants need to for of and or is are in on at it its big little lil mr mrs miss king queen lord god boy girl man guy dude bro baby daddy mommy mama papa real true best top just only so no not very too much more less lol xx xxx x official hot sexy bad good new old fat ugly dirty nasty cum slave master')
        .split(' ')
        .toSet();
