import 'dart:io';
import 'dart:math';

const int size = 10;
const List<int> shipSizes = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1];

class SeaBattle {
  List<List<String>> playerField = List.generate(
    size,
    (_) => List.filled(size, '·'),
  );
  List<List<String>> aiField = List.generate(
    size,
    (_) => List.filled(size, '·'),
  );
  List<List<String>> aiHidden = List.generate(
    size,
    (_) => List.filled(size, '·'),
  );

  Random random = Random();
  int playerScore = 0;
  int aiScore = 0;

  // ======== СТАТИСТИКА =========
  int playerHits = 0;
  int playerMisses = 0;
  int playerDestroyedShips = 0;

  int aiHits = 0;
  int aiMisses = 0;
  int aiDestroyedShips = 0;

  int totalShipCells() => shipSizes.reduce((a, b) => a + b);

  void start() {
    print('==== МОРСКОЙ БОЙ ====');
    print('1. Автоматическая расстановка кораблей');
    print('2. Ручная расстановка');

    int choice = 0;
    while (choice != 1 && choice != 2) {
      stdout.write('Выберите режим (1 или 2): ');
      String? input = stdin.readLineSync();
      choice = int.tryParse(input ?? '') ?? 0;
      if (choice != 1 && choice != 2) {
        print('Некорректный выбор. Введите 1 или 2.');
      }
    }

    if (choice == 1) {
      autoPlaceShips(playerField);
    } else {
      manualPlacement(playerField);
    }

    autoPlaceShips(aiField);
    gameLoop();
  }

  void manualPlacement(List<List<String>> field) {
    for (int ship in shipSizes) {
      bool placed = false;
      while (!placed) {
        printField(field);
        print(
          'Введите координаты корабля длиной $ship (например A5H или C3V):',
        );
        String? input = stdin.readLineSync();
        if (input == null || input.isEmpty) continue;
        input = input.toUpperCase().replaceAll(' ', '');
        if (input.length < 3) continue;
        int x = input.codeUnitAt(0) - 65;
        int y = int.tryParse(input.substring(1, input.length - 1)) ?? -1;
        String dir = input[input.length - 1];
        placed = placeShip(field, x, y - 1, ship, dir == 'H');
        if (!placed) print('Нельзя поставить корабль здесь.');
      }
    }
  }

  bool placeShip(
    List<List<String>> field,
    int x,
    int y,
    int length,
    bool horizontal,
  ) {
    if (horizontal) {
      if (x + length > size) return false;
    } else {
      if (y + length > size) return false;
    }

    // Проверка буфера вокруг корабля
    for (int i = 0; i < length; i++) {
      int nx = x + (horizontal ? i : 0);
      int ny = y + (horizontal ? 0 : i);

      for (int dy = -1; dy <= 1; dy++) {
        for (int dx = -1; dx <= 1; dx++) {
          int cx = nx + dx;
          int cy = ny + dy;
          if (cx >= 0 && cx < size && cy >= 0 && cy < size) {
            if (field[cy][cx] == '■') return false;
          }
        }
      }
    }

    // Размещение корабля
    for (int i = 0; i < length; i++) {
      int nx = x + (horizontal ? i : 0);
      int ny = y + (horizontal ? 0 : i);
      field[ny][nx] = '■';
    }
    return true;
  }

  void autoPlaceShips(List<List<String>> field) {
    for (int ship in shipSizes) {
      bool placed = false;
      while (!placed) {
        int x = random.nextInt(size);
        int y = random.nextInt(size);
        placed = placeShip(field, x, y, ship, random.nextBool());
      }
    }
  }

  void gameLoop() {
    bool gameOver = false;

    while (!gameOver) {
      print('\nВаше поле:');
      printField(playerField);

      print('\nПоле врага:');
      printField(aiHidden);

      stdout.write('\nВаш ход: ');
      String? move = stdin.readLineSync();
      if (move == null || move.isEmpty) continue;

      move = move.toUpperCase().replaceAll(' ', '');

      int x = move.codeUnitAt(0) - 65;
      int y = int.tryParse(move.substring(1)) ?? 0;

      String result = playerShot(x, y - 1);
      print(result);

      if (playerScore == totalShipCells()) {
        print('Вы победили!');
        gameOver = true;
        saveStats();
        break;
      }

      aiTurn();

      if (aiScore == totalShipCells()) {
        print('Компьютер победил!');
        gameOver = true;
        saveStats();
      }
    }
  }

  String playerShot(int x, int y) {
    if (aiField[y][x] == '■') {
      aiField[y][x] = 'X';
      aiHidden[y][x] = 'X';
      playerHits++;
      playerScore++;

      if (isShipDestroyed(aiField, x, y)) {
        playerDestroyedShips++;
        return 'Уничтожен корабль!';
      }
      return 'Попадание!';
    } else {
      aiHidden[y][x] = '○';
      playerMisses++;
      return 'Мимо.';
    }
  }

  void aiTurn() {
    while (true) {
      int x = random.nextInt(size);
      int y = random.nextInt(size);

      if (playerField[y][x] == '■') {
        playerField[y][x] = 'X';
        aiHits++;
        aiScore++;

        if (isShipDestroyed(playerField, x, y)) {
          aiDestroyedShips++;
          print('Компьютер уничтожил ваш корабль!');
        } else {
          print('Компьютер попал!');
        }
        break;
      } else if (playerField[y][x] == '·') {
        playerField[y][x] = '○';
        aiMisses++;
        print('Компьютер промахнулся.');
        break;
      }
    }
  }

  bool isShipDestroyed(List<List<String>> field, int x, int y) {
    List<List<int>> dirs = [
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ];

    for (var dir in dirs) {
      int nx = x + dir[0];
      int ny = y + dir[1];

      while (nx >= 0 && nx < size && ny >= 0 && ny < size) {
        if (field[ny][nx] == '■') return false;
        if (field[ny][nx] == '·' || field[ny][nx] == '○') break;
        nx += dir[0];
        ny += dir[1];
      }
    }
    return true;
  }

  // ==== ВЫВОД СТАТИСТИКИ В ФАЙЛ ====
  void saveStats() {
    final dir = Directory('game_stats');
    if (!dir.existsSync()) dir.createSync();

    final now = DateTime.now().toString().replaceAll(':', '-');
    final file = File('game_stats/stats_$now.txt');

    file.writeAsStringSync('''
==== Статистика игры "Морской бой" ====

Игрок:
  Попаданий: $playerHits
  Промахов: $playerMisses
  Уничтожено кораблей: $playerDestroyedShips
  Осталось целых сегментов: ${totalShipCells() - aiScore}/${totalShipCells()}

Компьютер:
  Попаданий: $aiHits
  Промахов: $aiMisses
  Уничтожено кораблей: $aiDestroyedShips
  Осталось целых сегментов: ${totalShipCells() - playerScore}/${totalShipCells()}

Дата сохранения: $now
''');

    print('\nСтатистика сохранена в файл:');
    print(file.path);
  }

  void printField(List<List<String>> field) {
    stdout.write('   '); // три пробела — под 2 цифры и один разделитель
    for (int i = 0; i < size; i++) {
      stdout.write('${String.fromCharCode(65 + i)} ');
    }
    print('');

    for (int i = 0; i < size; i++) {
      // Номер строки: два символа, затем пробел
      stdout.write('${(i + 1).toString().padLeft(2)} ');
      for (int j = 0; j < size; j++) {
        // Каждый символ клетки и ровно один пробел после него
        stdout.write('${field[i][j]} ');
      }
      print('');
    }
  }
}

void main() {
  SeaBattle game = SeaBattle();
  game.start();
}
