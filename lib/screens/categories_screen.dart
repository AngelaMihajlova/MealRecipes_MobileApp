import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/category_model.dart';
import '../widgets/category_card.dart';
import 'meals_screen.dart';
import 'meal_detail_screen.dart';
import '../models/meal_detail_model.dart';

class CategoriesScreen extends StatefulWidget {
  @override
  _CategoriesScreenState createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final ApiService api = ApiService();
  List<CategoryModel> _categories = [];
  List<CategoryModel> _filtered = [];
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _searchController.addListener(_onSearch);
  }

  void _onSearch() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      _filtered = _categories.where((c) => c.strCategory.toLowerCase().contains(q)).toList();
    });
  }

  Future<void> _loadCategories() async {
    setState(() => _loading = true);
    try {
      final cats = await api.getCategories();
      setState(() {
        _categories = cats;
        _filtered = cats;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading categories')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _showRandomRecipe() async {
    try {
      final meal = await api.getRandomMeal();
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => MealDetailScreen(mealId: meal.idMeal),
      ));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error fetching random recipe')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Categories'),
        actions: [
          IconButton(
            icon: Icon(Icons.shuffle),
            tooltip: 'Random recipe',
            onPressed: _showRandomRecipe,
          )
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadCategories,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search categories...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(8),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.9,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _filtered.length,
                itemBuilder: (ctx, i) {
                  final c = _filtered[i];
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        MealsScreen.routeName,
                        arguments: c.strCategory,
                      );
                    },
                    child: CategoryCard(category: c),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
