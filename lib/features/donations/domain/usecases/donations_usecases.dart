import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../home_feed/domain/entities/home_data.dart';
import '../entities/donation_case.dart';
import '../repositories/donations_repository.dart';

class GetDonations implements UseCase<PagedList<DonationCase>, String?> {
  GetDonations(this.repository);
  final DonationsRepository repository;
  @override
  Future<Either<Failure, PagedList<DonationCase>>> call(String? before) =>
      repository.list(before: before);
}

class GetDonation implements UseCase<DonationCase, int> {
  GetDonation(this.repository);
  final DonationsRepository repository;
  @override
  Future<Either<Failure, DonationCase>> call(int id) => repository.details(id);
}
