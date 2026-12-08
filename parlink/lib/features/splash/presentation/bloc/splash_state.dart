sealed class SplashState {
  const SplashState();
}

final class SplashInitial extends SplashState {
  const SplashInitial();
}

final class SplashLoading extends SplashState {
  const SplashLoading();
}

final class SplashCompleted extends SplashState {
  const SplashCompleted({required this.nextRoute});

  final String nextRoute;
}

final class SplashFailed extends SplashState {
  const SplashFailed(this.message);

  final String message;
}
