import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/safe_call.dart';
import '../../../home_feed/domain/entities/home_data.dart';
import '../../domain/entities/donation_case.dart';
import '../../domain/repositories/donations_repository.dart';
import '../datasources/donations_remote_datasource.dart';

class DonationsRepositoryImpl implements DonationsRepository {
  DonationsRepositoryImpl(this.remote, this.language);
  final DonationsRemoteDataSource remote;

  /// Current app language code, read at call time.
  final String Function() language;

  @override
  Future<Either<Failure, PagedList<DonationCase>>> list({String? before}) =>
      safeCall(() => remote.list(language(), before: before));
  @override
  Future<Either<Failure, DonationCase>> details(int id) =>
      safeCall(() => remote.details(id, language()));
}
