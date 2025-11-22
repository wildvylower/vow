//untuk budget
enum budgetStatus { DP, paid, pending } //status
enum filterBudget { noFilter, DP, paid, pending } //filter header
enum Category { venue, catering, decoration, others } // category

String getCategoryText(Category option) => option.name.toUpperCase(); //category
String getStatusText(budgetStatus option) => option.name.toUpperCase(); //status
String getFilterText(filterBudget option) { //filter header budget
  switch (option) {
    case filterBudget.noFilter: return 'Filter : No Filter';
    case filterBudget.DP: return 'Filter : DP';
    case filterBudget.paid: return 'Filter : Paid';
    case filterBudget.pending: return 'Filter : Pending';
  }
}
