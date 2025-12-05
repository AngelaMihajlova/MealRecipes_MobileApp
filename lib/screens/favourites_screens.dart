import 'package:flutter/material.dart';
import '../models/meal_summary_model.dart';
import 'meal_detail_screen.dart';

class FavouritesScreen extends StatelessWidget {
  static const routeName = '/favourites';

  final List<MealSummary> favouriteMeals;
  final Function(MealSummary) onToggleFavourite;

  const FavouritesScreen({
    super.key,
    required this.favouriteMeals,
    required this.onToggleFavourite,
  });

  @override
  Widget build(BuildContext context) {
    if (favouriteMeals.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Favourite Recipes')),
        body: const Center(
          child: Text('No favorite recipes yet 🙂'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Favourite Recipes')),
      body: ListView.builder(
        itemCount: favouriteMeals.length,
        itemBuilder: (context, index) {
          final meal = favouriteMeals[index];

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 12.0),
            child: ListTile(
              leading: Image.network(
                meal.strMealThumb,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
              title: Text(meal.strMeal),
              trailing: IconButton(
                icon: const Icon(Icons.favorite, color: Colors.red),
                onPressed: () => onToggleFavourite(meal),
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MealDetailScreen(mealId: meal.idMeal),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

