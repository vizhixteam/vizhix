import 'package:flutter/material.dart';

class AppColors {
  // MAIN BRAND
  static const Color primary = Color(
    0xFF8B5CF6,
  ); //Primary buttons, active tabs, main navigation, selected icons
  static const Color electricViolet = Color(
    0xFFA855F7,
  ); //Highlights, gradients, glowing borders, logo accents

  // NOVEL SECTION
  static const Color novels = Color(
    0xFFE6A23C,
  ); //Novel navigation, selected categories, chapter progress, bookmarks
  static const Color novelHighlight = Color(
    0xFFF5BD59,
  ); //Novel highlights, secondary accents, subtle gradients

  // COMICS & MANGA SECTION
  static const Color comics = Color(
    0xFFEC4899,
  ); //Comics navigation, selected genres, chapter progress, buttons
  static const Color comicsHighlight = Color(
    0xFFF472B6,
  ); //Highlights, gradients, badges, secondary accents

  // BACKGROUNDS
  static const Color black = Color(0xFF000000); //Comic and manga reading canvas
  static const Color background = Color(
    0xFF0D0B14,
  ); //Main app and novel reader background
  static const Color surface = Color(
    0xFF181526,
  ); //Cards, bottom sheets, menus, dialogs
  static const Color elevatedSurface = Color(
    0xFF211D30,
  ); //Elevated cards, Input fields, and selected surfaces
  static const Color border = Color(
    0xFF292438,
  ); //Card borders, seperators, outlines

  // TEXT
  static const Color primaryText = Color(0xFFF5F3FF); //Headings, titles
  static const Color novelText = Color(0xFFEDE9FE); //Novel reading text
  static const Color secondaryText = Color(
    0xFFA7A0B8,
  ); //Descriptions, subtitles
  static const Color mutedText = Color(0xFF777184); //Hints, disabled text
  static const Color pureWhite = Color(
    0xFFFFFFFF,
  ); //Specific high-contrast icons/text

  // STATUS COLORS
  static const Color success = Color(0xFF22C55E); //Success messages
  static const Color error = Color(0xFFEF4444); //Errors, delete warnings
  static const Color warning = Color(0xFFF59E0B); //Warnings
  static const Color info = Color(0xFF3B82F6); //Informational messages

  // OTHERS
  static const Color streak = Color(0xFFFF6B35);
  static const Color gift = Color(0xFFE11D48);
}