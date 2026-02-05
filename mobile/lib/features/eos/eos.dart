/// EOS Module Barrel Export
/// 
/// نهاية الخدمة - End of Service Module
library;

// Domain - Entities
export 'domain/entities/eos_enums.dart';
export 'domain/entities/eos_breakdown_entity.dart';
export 'domain/entities/termination_entity.dart';

// Domain - Repository Interface
export 'domain/repositories/eos_repository.dart';

// Data - Datasources
export 'data/datasources/eos_remote_datasource.dart';

// Data - Repositories
export 'data/repositories/eos_repository_impl.dart';

// Presentation - Bloc
export 'presentation/bloc/eos_bloc.dart';

// Presentation - Pages
export 'presentation/pages/eos_terminations_page.dart';
export 'presentation/pages/eos_calculate_page.dart';
export 'presentation/pages/eos_termination_details_page.dart';
