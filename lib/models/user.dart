class User {
  const User({
    required this.name,
    this.id = "",
    required this.email,
    required this.coffeeLevel,
  });

  final String id;
  final String name;
  final String email;
  final String coffeeLevel;
}
