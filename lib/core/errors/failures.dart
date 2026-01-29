import 'package:fpdart/fpdart.dart';

abstract class Failure {
  final String message;
  Failure(this.message);
}

class ServerFailure extends Failure {
  ServerFailure(super.message);
}

class CacheFailure extends Failure {
  CacheFailure(super.message);
}

class ImageProcessingFailure extends Failure {
  ImageProcessingFailure(super.message);
}

typedef Result<T> = Either<Failure, T>;
