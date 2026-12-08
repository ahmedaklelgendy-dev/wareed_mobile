import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../home_feed/domain/entities/home_data.dart';
import '../entities/donation_case.dart';

abstract interface class DonationsRepository {
  Future<Either<Failure, PagedList<DonationCase>>> list({String? before});
  Future<Either<Failure, DonationCase>> details(int id);
}
